import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../models/mix_models.dart';
import '../services/storage_service.dart';
import '../widgets/batch_photo_card.dart';
import '../widgets/material_counter_card.dart';
import '../widgets/mix_reference_table.dart';
import '../widgets/wc_gauge.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const Color _primaryBlue = Color(0xFF0B4F9C);
  static const Color _surfaceBg = Color(0xFFF3F6FB);
  static const Color _cementColor = Color(0xFF334155);
  static const Color _sandColor = Color(0xFFD97706);
  static const Color _aggColor = Color(0xFF0369A1);

  int _tabIndex = 0;

  // Controllers
  final _siteController = TextEditingController();
  final _partController = TextEditingController();
  final _waterController = TextEditingController();
  final _pansPerBagController = TextEditingController(text: '3');
  final _cementController = TextEditingController(text: '0');
  final _sandController = TextEditingController(text: '0');
  final _aggController = TextEditingController(text: '0');
  final _historySearchController = TextEditingController();

  // State
  WaterUnit _waterUnit = WaterUnit.lit;
  double _pansPerBag = 3.0;
  double _cementBags = 0.0;
  double _sandPans = 0.0;
  double _aggPans = 0.0;
  bool _resetAfterDetermine = true;
  double _targetRefBags = 1.0;

  MixEvaluation _lastResult = MixCalculator.evaluate(
    waterVolume: 0,
    waterUnit: WaterUnit.lit,
    pansPerBag: 3,
    cementBags: 0,
    sandPans: 0,
    aggPans: 0,
  );
  bool _hasResult = false;
  List<MixRecord> _history = [];
  String _searchQuery = '';
  bool _loading = true;
  final ImagePicker _imagePicker = ImagePicker();
  String? _stagedPhotoPath;

  @override
  void initState() {
    super.initState();
    _initData();
  }

  Future<void> _initData() async {
    final prefs = await StorageService.loadPreferences();
    final history = await StorageService.loadHistory();
    if (!mounted) return;
    setState(() {
      _siteController.text = prefs.site;
      _partController.text = prefs.structuralPart;
      _waterUnit = prefs.waterUnit;
      _pansPerBag = prefs.pansPerBag > 0 ? prefs.pansPerBag : 3.0;
      _pansPerBagController.text = formatMixNumber(_pansPerBag, decimals: 2);
      _resetAfterDetermine = prefs.resetAfterDetermine;
      _history = history;
      _loading = false;
    });
  }

  Future<void> _persistPrefs() async {
    await StorageService.savePreferences(
      site: _siteController.text,
      structuralPart: _partController.text,
      waterUnit: _waterUnit,
      pansPerBag: _pansPerBag,
      resetAfterDetermine: _resetAfterDetermine,
    );
  }

  @override
  void dispose() {
    _siteController.dispose();
    _partController.dispose();
    _waterController.dispose();
    _pansPerBagController.dispose();
    _cementController.dispose();
    _sandController.dispose();
    _aggController.dispose();
    _historySearchController.dispose();
    super.dispose();
  }

  double get _enteredWater =>
      double.tryParse(_waterController.text.trim()) ?? 0.0;

  MixEvaluation get _liveEval => MixCalculator.evaluate(
    waterVolume: _enteredWater,
    waterUnit: _waterUnit,
    pansPerBag: _pansPerBag,
    cementBags: _cementBags,
    sandPans: _sandPans,
    aggPans: _aggPans,
  );

  void _updateCounter(String field, double nextValue) {
    final safe = nextValue < 0
        ? 0.0
        : (nextValue * 1000).round() / 1000.0;
    setState(() {
      switch (field) {
        case 'cement':
          _cementBags = safe;
          _cementController.text = formatMixNumber(safe, decimals: 3);
        case 'sand':
          _sandPans = safe;
          _sandController.text = formatMixNumber(safe, decimals: 3);
        case 'agg':
          _aggPans = safe;
          _aggController.text = formatMixNumber(safe, decimals: 3);
      }
    });
  }

  void _setCounterFromText(String field, String raw) {
    final parsed = double.tryParse(raw.trim()) ?? 0.0;
    final safe = parsed < 0 ? 0.0 : (parsed * 1000).round() / 1000.0;
    setState(() {
      switch (field) {
        case 'cement':
          _cementBags = safe;
        case 'sand':
          _sandPans = safe;
        case 'agg':
          _aggPans = safe;
      }
    });
  }

  void _setPansPerBag(double value) {
    final safe = value <= 0 ? 0.0 : (value * 100).round() / 100.0;
    setState(() {
      _pansPerBag = safe;
      _pansPerBagController.text = formatMixNumber(safe, decimals: 2);
    });
    _persistPrefs();
  }

  Future<XFile?> _captureImage(ImageSource source) async {
    try {
      return await _imagePicker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 82,
      );
    } on PlatformException catch (e) {
      _showSnack(
        'Could not open ${source == ImageSource.camera ? 'camera' : 'gallery'}: ${e.message ?? e.code}',
        isError: true,
      );
      return null;
    } catch (e) {
      _showSnack('Could not pick photo: $e', isError: true);
      return null;
    }
  }

  Future<void> _pickStagedPhoto(ImageSource source) async {
    final picked = await _captureImage(source);
    if (picked == null || !mounted) return;
    HapticFeedback.selectionClick();
    setState(() => _stagedPhotoPath = picked.path);
  }

  Future<void> _showPhotoSourceSheet(MixRecord record) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                record.hasPhoto
                    ? 'Replace Concrete Photo'
                    : 'Add Concrete Photo',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => Navigator.pop(ctx, ImageSource.camera),
                style: FilledButton.styleFrom(
                  backgroundColor: _primaryBlue,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.camera_alt_rounded),
                label: const Text(
                  'Take Photo with Camera',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => Navigator.pop(ctx, ImageSource.gallery),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text(
                  'Choose from Gallery',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null) return;
    await _attachPhotoToRecord(record, source);
  }

  Future<void> _attachPhotoToRecord(
    MixRecord record,
    ImageSource source,
  ) async {
    final picked = await _captureImage(source);
    if (picked == null) return;
    final savedPath = await PhotoStorageService.savePhoto(
      picked.path,
      recordId: '${record.id}_${DateTime.now().millisecondsSinceEpoch}',
    );
    if (record.hasPhoto) {
      await PhotoStorageService.deletePhoto(record.photoPath);
    }
    final updated = _history
        .map((r) => r.id == record.id ? r.copyWith(photoPath: savedPath) : r)
        .toList();
    await StorageService.saveHistory(updated);
    if (!mounted) return;
    setState(() => _history = updated);
    _showSnack('Concrete photo saved to ${record.grade} record.');
  }

  Future<void> _shareRecord(MixRecord record) async {
    try {
      await CsvExporter.shareRecord(record);
    } catch (e) {
      _showSnack('Share failed: $e', isError: true);
    }
  }

  Future<void> _determineMix() async {
    FocusScope.of(context).unfocus();

    if (_pansPerBag <= 0) {
      _showSnack(
        'Enter how many pans equal 1 bag (50 kg) of cement.',
        isError: true,
      );
      return;
    }

    if (_cementBags <= 0) {
      _showSnack(
        'Enter cement bag count (at least 0.5 bag) before determining.',
        isError: true,
      );
      return;
    }

    final now = DateTime.now();
    final recordId = now.microsecondsSinceEpoch.toString();
    String? savedPhotoPath;
    if (_stagedPhotoPath != null && _stagedPhotoPath!.isNotEmpty) {
      try {
        savedPhotoPath = await PhotoStorageService.savePhoto(
          _stagedPhotoPath!,
          recordId: recordId,
        );
      } catch (e) {
        _showSnack('Could not save photo copy: $e', isError: true);
      }
    }

    final eval = _liveEval;
    final record = MixRecord.fromEvaluation(
      id: recordId,
      timestamp: now,
      site: _siteController.text,
      structuralPart: _partController.text,
      eval: eval,
      photoPath: savedPhotoPath,
    );

    final updated = [record, ..._history];
    await StorageService.saveHistory(updated);
    await _persistPrefs();
    HapticFeedback.mediumImpact();

    setState(() {
      _lastResult = eval;
      _hasResult = true;
      _history = updated;
      if (_resetAfterDetermine) {
        _cementBags = 0;
        _sandPans = 0;
        _aggPans = 0;
        _cementController.text = '0';
        _sandController.text = '0';
        _aggController.text = '0';
        _stagedPhotoPath = null;
      }
    });

    _showSnack(
      savedPhotoPath != null
          ? 'Saved ${eval.gradeLabel} (${eval.ratioText}) with site photo.'
          : 'Saved ${eval.gradeLabel} (${eval.ratioText}) to mix history.',
    );
  }

  Future<void> _deleteRecord(MixRecord record) async {
    await PhotoStorageService.deletePhoto(record.photoPath);
    final updated = _history.where((r) => r.id != record.id).toList();
    await StorageService.saveHistory(updated);
    setState(() => _history = updated);
    _showSnack('Batch record deleted.');
  }

  Future<void> _confirmClearHistory() async {
    if (_history.isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear all history?'),
        content: Text(
          'This will permanently remove all ${_history.length} saved batch records and their photos from this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await PhotoStorageService.deleteAllPhotos(_history);
      await StorageService.saveHistory([]);
      setState(() => _history = []);
      _showSnack('All mix records cleared.');
    }
  }

  Future<void> _exportCsv() async {
    if (_history.isEmpty) {
      _showSnack('No mix records to export yet.', isError: true);
      return;
    }
    try {
      await CsvExporter.shareCsv(_history);
    } catch (e) {
      _showSnack('Export failed: $e', isError: true);
    }
  }

  Future<void> _copyCsv() async {
    if (_history.isEmpty) {
      _showSnack('No mix records to copy yet.', isError: true);
      return;
    }
    final csv = CsvExporter.buildCsv(_history);
    await Clipboard.setData(ClipboardData(text: csv));
    _showSnack('CSV copied to clipboard (${_history.length} records).');
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError
              ? const Color(0xFFDC2626)
              : const Color(0xFF0F172A),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _surfaceBg,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: IndexedStack(
                    index: _tabIndex,
                    children: [
                      _buildCalculatorTab(),
                      _buildReferenceTab(),
                      _buildHistoryTab(),
                    ],
                  ),
                ),
              ],
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) {
          HapticFeedback.selectionClick();
          setState(() => _tabIndex = i);
        },
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFDBEAFE),
        elevation: 6,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.calculate_outlined),
            selectedIcon: Icon(Icons.calculate_rounded, color: _primaryBlue),
            label: 'Mix Calc',
          ),
          const NavigationDestination(
            icon: Icon(Icons.table_chart_outlined),
            selectedIcon: Icon(Icons.table_chart_rounded, color: _primaryBlue),
            label: 'Reference',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: _history.isNotEmpty,
              label: Text('${_history.length}'),
              child: const Icon(Icons.history_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: _history.isNotEmpty,
              label: Text('${_history.length}'),
              child: const Icon(Icons.history_rounded, color: _primaryBlue),
            ),
            label: 'History',
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final topPad = MediaQuery.of(context).padding.top;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(16, topPad + 12, 16, 14),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF072F64), Color(0xFF0B4F9C), Color(0xFF1565C0)],
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x33072F64),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.75),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Image.asset(
              'assets/images/app_logo.png',
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'APRICITY',
                  style: TextStyle(
                    color: Color(0xFF93C5FD),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2.0,
                    height: 1.0,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Concrete Nominal Mix Determinator',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.2,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.28),
                        ),
                      ),
                      child: const Text(
                        'IS 456 • BAG-TO-PAN',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '50 kg bag',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==================== TAB 1: CALCULATOR ====================

  Widget _buildCalculatorTab() {
    final live = _liveEval;
    final kgPerPan = _pansPerBag > 0 ? kCementBagWeightKg / _pansPerBag : 0.0;
    final cementEquivPans = _cementBags * (_pansPerBag > 0 ? _pansPerBag : 0);
    final cementKg = _cementBags * kCementBagWeightKg;

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
      children: [
        // 1. Site & Water Card
        _SectionCard(
          title: 'Site & Water Details',
          icon: Icons.location_city_rounded,
          accentColor: _primaryBlue,
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _CompactField(
                      controller: _siteController,
                      label: 'Site of Work',
                      hint: 'e.g. Block A Villa',
                      icon: Icons.home_work_outlined,
                      onChanged: (_) => _persistPrefs(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _CompactField(
                      controller: _partController,
                      label: 'Structural Part',
                      hint: 'e.g. Roof Slab',
                      icon: Icons.layers_outlined,
                      onChanged: (_) => _persistPrefs(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    flex: 5,
                    child: _CompactField(
                      controller: _waterController,
                      label: 'Water Volume',
                      hint: '0',
                      icon: Icons.water_drop_outlined,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d{0,3}'),
                        ),
                      ],
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Unit',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF475569),
                          ),
                        ),
                        const SizedBox(height: 5),
                        SegmentedButton<WaterUnit>(
                          segments: const [
                            ButtonSegment(
                              value: WaterUnit.lit,
                              label: Text('lit'),
                            ),
                            ButtonSegment(
                              value: WaterUnit.m3,
                              label: Text('m³'),
                            ),
                          ],
                          selected: {_waterUnit},
                          showSelectedIcon: false,
                          style: ButtonStyle(
                            visualDensity: VisualDensity.compact,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: WidgetStatePropertyAll(
                              RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                          ),
                          onSelectionChanged: (set) {
                            setState(() => _waterUnit = set.first);
                            _persistPrefs();
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (_enteredWater > 0) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Water weight = ${_waterUnit.toKg(_enteredWater).toStringAsFixed(1)} kg  (1 lit = 1 kg)',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0284C7),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 2. Bag-to-Pan Calibration Card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFEEF4FF), Color(0xFFF5F3FF)],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFBFDBFE), width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: _primaryBlue,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.straighten_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '1 Bag Cement (50 kg) Calibration',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        Text(
                          'How many measuring pans fit one 50 kg bag?',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF475569),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text(
                    '1 bag (50 kg)  =',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 82,
                    height: 44,
                    child: TextField(
                      controller: _pansPerBagController,
                      textAlign: TextAlign.center,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d{0,2}'),
                        ),
                      ],
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: _primaryBlue,
                      ),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(11),
                          borderSide: const BorderSide(
                            color: Color(0xFF93C5FD),
                            width: 1.5,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(11),
                          borderSide: const BorderSide(
                            color: Color(0xFF93C5FD),
                            width: 1.5,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(11),
                          borderSide: const BorderSide(
                            color: _primaryBlue,
                            width: 2,
                          ),
                        ),
                      ),
                      onChanged: (raw) {
                        final parsed = double.tryParse(raw.trim()) ?? 0.0;
                        setState(() => _pansPerBag = parsed);
                        if (parsed > 0) _persistPrefs();
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'pans (units)',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Quick preset chips
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [1, 2, 3, 4, 5].map((preset) {
                  final selected = (_pansPerBag - preset).abs() < 0.001;
                  return ChoiceChip(
                    label: Text('$preset'),
                    selected: selected,
                    visualDensity: VisualDensity.compact,
                    selectedColor: _primaryBlue,
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                      color: selected ? Colors.white : const Color(0xFF334155),
                    ),
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      _setPansPerBag(preset.toDouble());
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFDBEAFE)),
                ),
                child: Text(
                  _pansPerBag > 0
                      ? '50 kg split into ${formatMixNumber(_pansPerBag)} pans  →  1 pan ≈ ${kgPerPan.toStringAsFixed(2)} kg cement'
                      : 'Please enter a value greater than 0 pans per bag.',
                  style: TextStyle(
                    fontSize: 11.8,
                    fontWeight: FontWeight.w700,
                    color: _pansPerBag > 0
                        ? const Color(0xFF1E3A8A)
                        : const Color(0xFFDC2626),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 3. Batch Counters Banner
        Row(
          children: [
            const Icon(
              Icons.touch_app_rounded,
              size: 16,
              color: Color(0xFF475569),
            ),
            const SizedBox(width: 6),
            const Expanded(
              child: Text(
                'BATCH COUNT  •  Cement in BAGS, rest in PANS',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                  color: Color(0xFF475569),
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () {
                _updateCounter('cement', 0);
                _updateCounter('sand', 0);
                _updateCounter('agg', 0);
              },
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              icon: const Icon(Icons.refresh_rounded, size: 15),
              label: const Text(
                'Zero',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),

        // Cement counter (BAGS!)
        MaterialCounterCard(
          title: 'Cement',
          unitBadge: 'BAGS (50 kg)',
          accentColor: _cementColor,
          icon: Icons.inventory_2_rounded,
          controller: _cementController,
          subtitle: _cementBags > 0 && _pansPerBag > 0
              ? '= ${formatMixNumber(cementEquivPans)} pans  •  ${formatMixNumber(cementKg)} kg'
              : 'Count whole or half bags poured',
          onDelta: (d) => _updateCounter('cement', _cementBags + d),
          onChanged: (raw) => _setCounterFromText('cement', raw),
        ),
        const SizedBox(height: 10),

        // Sand counter (PANS!)
        MaterialCounterCard(
          title: 'Sand (Fine Agg.)',
          unitBadge: 'PANS',
          accentColor: _sandColor,
          icon: Icons.grain_rounded,
          controller: _sandController,
          subtitle: 'Volume units measured in pans',
          onDelta: (d) => _updateCounter('sand', _sandPans + d),
          onChanged: (raw) => _setCounterFromText('sand', raw),
        ),
        const SizedBox(height: 10),

        // Coarse Aggregate counter (PANS!)
        MaterialCounterCard(
          title: 'Coarse Aggregate',
          unitBadge: 'PANS',
          accentColor: _aggColor,
          icon: Icons.hexagon_outlined,
          controller: _aggController,
          subtitle: 'Volume units measured in pans',
          onDelta: (d) => _updateCounter('agg', _aggPans + d),
          onChanged: (raw) => _setCounterFromText('agg', raw),
        ),
        const SizedBox(height: 12),

        // Live preview strip
        if (live.isValid) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.bolt_rounded,
                  color: Color(0xFFFBBF24),
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Preview: ${live.ratioText}  •  ${live.gradeLabel}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  'W/C ${live.wcRatio.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: Color(0xFF7DD3FC),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],

        // Site Concrete Photo Card
        BatchPhotoCard(
          photoPath: _stagedPhotoPath,
          onCamera: () => _pickStagedPhoto(ImageSource.camera),
          onGallery: () => _pickStagedPhoto(ImageSource.gallery),
          onRemove: () => setState(() => _stagedPhotoPath = null),
          onPreview: () {
            if (_stagedPhotoPath == null) return;
            PhotoViewerDialog.show(
              context,
              photoPath: _stagedPhotoPath!,
              title: 'Site Concrete Photo (Preview)',
              subtitle: _siteController.text.trim().isEmpty
                  ? 'Will be saved when you tap Determine'
                  : _siteController.text.trim(),
            );
          },
        ),
        const SizedBox(height: 12),

        // Auto-reset toggle
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFDCE6F1)),
          ),
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Reset counters after Determine',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    Text(
                      'Keeps site, water & bag-to-pan setting ready',
                      style: TextStyle(
                        fontSize: 11,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: _resetAfterDetermine,
                activeTrackColor: _primaryBlue,
                onChanged: (v) {
                  setState(() => _resetAfterDetermine = v);
                  _persistPrefs();
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Primary CTA Button
        SizedBox(
          height: 56,
          child: FilledButton.icon(
            onPressed: _determineMix,
            style: FilledButton.styleFrom(
              backgroundColor: _primaryBlue,
              foregroundColor: Colors.white,
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            icon: const Icon(Icons.check_circle_outline_rounded, size: 22),
            label: const Text(
              'DETERMINE & SAVE MIX',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.7,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Result Card
        _buildResultCard(),
      ],
    );
  }

  Widget _buildResultCard() {
    final res = _lastResult;
    final Color badgeBg;
    final Color badgeFg;
    final Color badgeBorder;

    if (!_hasResult) {
      badgeBg = const Color(0xFFF1F5F9);
      badgeFg = const Color(0xFF475569);
      badgeBorder = const Color(0xFFCBD5E1);
    } else if (res.isExactMatch) {
      badgeBg = const Color(0xFFE0EEFF);
      badgeFg = _primaryBlue;
      badgeBorder = _primaryBlue;
    } else if (res.isBetweenGrades) {
      badgeBg = const Color(0xFFFEF3C7);
      badgeFg = const Color(0xFFB45309);
      badgeBorder = const Color(0xFFD97706);
    } else {
      badgeBg = const Color(0xFFFEE2E2);
      badgeFg = const Color(0xFFB91C1C);
      badgeBorder = const Color(0xFFDC2626);
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _hasResult
              ? badgeBorder.withValues(alpha: 0.5)
              : const Color(0xFFD8E2EE),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          // Grade banner
          Text(
            _hasResult ? 'LAST DETERMINED GRADE' : 'CONCRETE GRADE',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: badgeBorder, width: 2),
            ),
            child: Column(
              children: [
                Text(
                  _hasResult ? res.gradeLabel : 'M —',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: _hasResult && res.gradeLabel.length > 8 ? 22 : 30,
                    fontWeight: FontWeight.w900,
                    color: badgeFg,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _hasResult
                      ? 'Volume Ratio: ${res.ratioText}'
                      : 'Enter batch counts and press Determine',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: badgeFg.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // W/C Gauge
          WcGauge(wcRatio: _hasResult ? res.wcRatio : 0, status: res.wcStatus),
          const SizedBox(height: 14),
          const Divider(height: 1, color: Color(0xFFE2E8F0)),
          const SizedBox(height: 12),

          // Calculation Summary Chips
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              _InfoPill(
                label: 'Water',
                value: '${res.waterKg.toStringAsFixed(1)} kg',
                color: const Color(0xFF0284C7),
              ),
              _InfoPill(
                label: 'Cement',
                value:
                    '${formatMixNumber(res.cementBags)} bag (${res.cementKg.toStringAsFixed(0)} kg)',
                color: _cementColor,
              ),
              if (_hasResult)
                _InfoPill(
                  label: 'Equiv. Volume',
                  value:
                      '${formatMixNumber(res.cementEquivPans)}C : ${formatMixNumber(res.sandPans)}S : ${formatMixNumber(res.aggPans)}A pans',
                  color: _primaryBlue,
                ),
            ],
          ),

          if (_hasResult) ...[
            const SizedBox(height: 14),
            MixReferenceTable(
              pansPerBag: res.pansPerBag,
              matchedIndex: res.matchedIndex,
              rangeStartIndex: res.rangeStartIndex,
              rangeEndIndex: res.rangeEndIndex,
              compact: true,
            ),
          ],
        ],
      ),
    );
  }

  // ==================== TAB 2: REFERENCE ====================

  Widget _buildReferenceTab() {
    final safePans = _pansPerBag > 0 ? _pansPerBag : 3.0;
    final kgPerPan = kCementBagWeightKg / safePans;
    final scaledPans = safePans * _targetRefBags;

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFD8E2EE)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'IS 456 Site Batching Guide',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Based on your calibration: 1 bag (50 kg) = ${formatMixNumber(safePans)} pans  (≈ ${kgPerPan.toStringAsFixed(2)} kg/pan)',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF475569),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Text(
                    'Show pans for:  ',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF334155),
                    ),
                  ),
                  for (final b in [0.5, 1.0, 2.0]) ...[
                    ChoiceChip(
                      label: Text('${formatMixNumber(b)} bag${b == 1 ? '' : 's'}'),
                      selected: (_targetRefBags - b).abs() < 0.001,
                      visualDensity: VisualDensity.compact,
                      selectedColor: _primaryBlue,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: (_targetRefBags - b).abs() < 0.001
                            ? Colors.white
                            : const Color(0xFF334155),
                      ),
                      onSelected: (_) => setState(() => _targetRefBags = b),
                    ),
                    const SizedBox(width: 6),
                  ],
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        MixReferenceTable(
          pansPerBag: scaledPans,
          matchedIndex: _hasResult ? _lastResult.matchedIndex : null,
          rangeStartIndex: _hasResult ? _lastResult.rangeStartIndex : null,
          rangeEndIndex: _hasResult ? _lastResult.rangeEndIndex : null,
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFBEB),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFFDE68A)),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.lightbulb_outline_rounded,
                    color: Color(0xFFB45309),
                    size: 18,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'How the Bag-to-Pan Formula Works',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF92400E),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 6),
              Text(
                '• Cement Weight (kg) = Cement Bags × 50\n'
                '• Cement Volume (pans) = Cement Bags × Pans per Bag\n'
                '• Mix Ratio = 1 : (Sand pans ÷ Cement pans) : (Agg pans ÷ Cement pans)\n'
                '• W/C Ratio = Water (kg) ÷ Cement (kg)',
                style: TextStyle(
                  fontSize: 12.2,
                  height: 1.5,
                  color: Color(0xFF78350F),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Center(
          child: Column(
            children: [
              Text(
                'Aaron • Concrete Mix Engineering Utility',
                style: TextStyle(
                  fontSize: 12.5,
                  fontStyle: FontStyle.italic,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Works 100% offline on construction sites',
                style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ==================== TAB 3: HISTORY ====================

  Widget _buildHistoryTab() {
    final totalBags = _history.fold<double>(0, (s, r) => s + r.cementBags);
    final avgWc = _history.isEmpty
        ? 0.0
        : _history.fold<double>(0, (s, r) => s + r.wc) / _history.length;

    final query = _searchQuery.trim().toLowerCase();
    final filtered = query.isEmpty
        ? _history
        : _history.where((r) {
            return r.site.toLowerCase().contains(query) ||
                r.structuralPart.toLowerCase().contains(query) ||
                r.grade.toLowerCase().contains(query) ||
                r.date.contains(query);
          }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
      children: [
        // KPI Summary Row
        Row(
          children: [
            Expanded(
              child: _KpiCard(
                label: 'Batches',
                value: '${_history.length}',
                color: _primaryBlue,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _KpiCard(
                label: 'Cement Used',
                value: '${formatMixNumber(totalBags)} bags',
                color: _cementColor,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _KpiCard(
                label: 'Avg W/C',
                value: avgWc.toStringAsFixed(2),
                color: const Color(0xFF059669),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Export & Actions
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 46,
                child: FilledButton.icon(
                  onPressed: _exportCsv,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF059669),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.share_rounded, size: 18),
                  label: const Text(
                    'Export Excel (CSV)',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              onPressed: _copyCsv,
              tooltip: 'Copy CSV',
              icon: const Icon(Icons.copy_rounded),
            ),
            IconButton.filledTonal(
              onPressed: _history.isEmpty ? null : _confirmClearHistory,
              tooltip: 'Clear all',
              style: IconButton.styleFrom(
                foregroundColor: const Color(0xFFDC2626),
              ),
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (_history.isNotEmpty) ...[
          TextField(
            controller: _historySearchController,
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: InputDecoration(
              hintText: 'Filter by site, part, grade or date...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchQuery.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () {
                        _historySearchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    ),
              filled: true,
              fillColor: Colors.white,
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFD8E2EE)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFD8E2EE)),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],

        if (filtered.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 42, horizontal: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFD8E2EE)),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.assignment_outlined,
                  size: 46,
                  color: Colors.blueGrey.shade200,
                ),
                const SizedBox(height: 10),
                Text(
                  _history.isEmpty
                      ? 'No mix records yet'
                      : 'No records match "$_searchQuery"',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF475569),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _history.isEmpty
                      ? 'Record a batch in Mix Calc to build your site log.'
                      : 'Try clearing the search filter.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF94A3B8),
                  ),
                ),
              ],
            ),
          )
        else
          ...filtered.map(
            (r) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _HistoryCard(
                record: r,
                onDelete: () => _deleteRecord(r),
                onAddOrReplacePhoto: () => _showPhotoSourceSheet(r),
                onShare: () => _shareRecord(r),
                onViewPhoto: () {
                  if (!r.hasPhoto) return;
                  PhotoViewerDialog.show(
                    context,
                    photoPath: r.photoPath!,
                    title: '${r.grade} • ${r.site}',
                    subtitle: '${r.structuralPart}  •  ${r.date} ${r.time}',
                    record: r,
                    onShare: () => _shareRecord(r),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.accentColor,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Color accentColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD8E2EE)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: accentColor),
              const SizedBox(width: 7),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF0F172A),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _CompactField extends StatelessWidget {
  const _CompactField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.keyboardType,
    this.inputFormatters,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Color(0xFF475569),
          ),
        ),
        const SizedBox(height: 5),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          onChanged: onChanged,
          style: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(
              fontWeight: FontWeight.w500,
              color: Color(0xFF94A3B8),
            ),
            prefixIcon: Icon(icon, size: 18, color: const Color(0xFF64748B)),
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 11,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: const BorderSide(
                color: Color(0xFF0B4F9C),
                width: 1.8,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: RichText(
        text: TextSpan(
          style: TextStyle(fontSize: 11.5, color: color),
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            TextSpan(
              text: value,
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ],
        ),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD8E2EE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
    required this.record,
    required this.onDelete,
    required this.onAddOrReplacePhoto,
    required this.onShare,
    required this.onViewPhoto,
  });

  final MixRecord record;
  final VoidCallback onDelete;
  final VoidCallback onAddOrReplacePhoto;
  final VoidCallback onShare;
  final VoidCallback onViewPhoto;

  @override
  Widget build(BuildContext context) {
    final isExact = kNominalMixes.any((m) => m.grade == record.grade);
    final isBetween = record.grade.startsWith('Between');
    final badgeColor = isExact
        ? const Color(0xFF0B4F9C)
        : isBetween
        ? const Color(0xFFD97706)
        : const Color(0xFFDC2626);

    final hasPhotoFile =
        record.hasPhoto && File(record.photoPath!).existsSync();

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD8E2EE)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: badgeColor.withValues(alpha: 0.4)),
                ),
                child: Text(
                  record.grade,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: badgeColor,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${record.date} • ${record.time}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF64748B),
                  ),
                ),
              ),
              IconButton(
                onPressed: onDelete,
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: Color(0xFF94A3B8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${record.site}  •  ${record.structuralPart}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Mix: ${record.mix}   |   W/C: ${record.wc.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF334155),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 5,
                      children: [
                        _MiniTag(
                          'Cement: ${formatMixNumber(record.cementBags)} bag (${formatMixNumber(record.cementEquivPans)} pans)',
                        ),
                        _MiniTag('Sand: ${formatMixNumber(record.sandPans)} pans'),
                        _MiniTag('Agg: ${formatMixNumber(record.aggPans)} pans'),
                        _MiniTag(
                          'Water: ${formatMixNumber(record.waterVolume)} ${record.waterUnit} (${record.waterKg.toStringAsFixed(0)} kg)',
                        ),
                        _MiniTag(
                          '1 bag = ${formatMixNumber(record.pansPerBag)} pans',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (hasPhotoFile) ...[
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: onViewPhoto,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Image.file(
                          File(record.photoPath!),
                          width: 82,
                          height: 82,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stack) => Container(
                            width: 82,
                            height: 82,
                            color: const Color(0xFFF1F5F9),
                            child: const Icon(
                              Icons.broken_image_outlined,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                        ),
                        Container(
                          margin: const EdgeInsets.all(4),
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(
                            Icons.zoom_in_rounded,
                            size: 13,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          const Divider(height: 1, color: Color(0xFFE2E8F0)),
          const SizedBox(height: 4),
          Row(
            children: [
              TextButton.icon(
                onPressed: onAddOrReplacePhoto,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  foregroundColor: const Color(0xFF0B4F9C),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                icon: Icon(
                  hasPhotoFile
                      ? Icons.photo_camera_outlined
                      : Icons.add_a_photo_outlined,
                  size: 15,
                ),
                label: Text(
                  hasPhotoFile ? 'Update Photo' : 'Add Photo',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: onShare,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  foregroundColor: const Color(0xFF059669),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                icon: const Icon(Icons.share_rounded, size: 15),
                label: Text(
                  hasPhotoFile ? 'Share w/ Photo' : 'Share',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniTag extends StatelessWidget {
  const _MiniTag(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: Color(0xFF475569),
        ),
      ),
    );
  }
}
