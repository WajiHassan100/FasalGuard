import 'dart:convert';
import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fasalguard/core/data/asset_json_loader.dart';
import 'package:fasalguard/core/data/data_providers.dart';
import 'package:fasalguard/core/data/firestore_paths.dart';
import 'package:fasalguard/core/data/firestore_providers.dart';
import 'package:fasalguard/core/l10n/generated/app_localizations.dart';
import 'package:fasalguard/core/l10n/locale_provider.dart';
import 'package:fasalguard/core/theme/app_theme.dart';
import 'package:fasalguard/features/admin/data/firestore_admin_service.dart';
import 'package:fasalguard/features/admin/domain/admin_repository.dart';
import 'package:fasalguard/features/admin/domain/mandi_bulk_paste_parser.dart';
import 'package:fasalguard/features/admin/presentation/admin_providers.dart';
import 'package:fasalguard/features/admin/presentation/admin_tools_screen.dart';
import 'package:fasalguard/features/mandi/data/mandi_price_firestore_mapper.dart';
import 'package:fasalguard/features/mandi/domain/mandi_rate.dart';
import 'package:fasalguard/features/profile/domain/pakistan_cities.dart';

class _DiskAssetJsonLoader implements AssetJsonLoader {
  const _DiskAssetJsonLoader(this.assets);

  final Map<String, Map<String, dynamic>> assets;

  @override
  Future<Map<String, dynamic>> loadObject(String assetPath) async =>
      assets[assetPath]!;
}

Map<String, Map<String, dynamic>> _loadSeeds() {
  const paths = <String>[
    'assets/data/crops.json',
    'assets/data/diseases.json',
    'assets/data/treatments.json',
    'assets/data/products.json',
    'assets/data/mandi_seed.json',
    'assets/data/mandi_markets.json',
  ];
  return <String, Map<String, dynamic>>{
    for (final path in paths)
      path: jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>,
  };
}

Future<void> _putMandiDoc(
  FakeFirebaseFirestore firestore, {
  required String cropId,
  required String cityId,
  required String date,
  required int pricePkr,
  MandiPriceSource source = MandiPriceSource.adminManual,
  String? sourceNote,
}) async {
  final entry = MandiPriceEntry(
    cropId: cropId,
    cityId: cityId,
    date: date,
    pricePerMaund: pricePkr,
    source: source,
    sourceNote: sourceNote ?? (source == MandiPriceSource.adminManual ? 'Admin entry' : null),
    isDemo: source == MandiPriceSource.demoGenerator,
    enteredAt: DateTime.utc(2026, 12, 18, 6),
  );
  await firestore
      .doc(FirestorePaths.mandiPriceDoc(cropId, cityId, date))
      .set(MandiPriceFirestoreMapper.toFirestore(entry));
}

Future<void> _scrollToWidget(
  WidgetTester tester,
  Finder target, {
  double delta = 260,
}) async {
  final scrollable = find
      .descendant(
        of: find.byType(AdminToolsScreen),
        matching: find.byType(Scrollable),
      )
      .first;
  await tester.scrollUntilVisible(target, delta, scrollable: scrollable);
  await Scrollable.ensureVisible(tester.element(target), alignment: 0.4);
  await tester.pumpAndSettle();
}

void main() {
  late Map<String, Map<String, dynamic>> seedAssets;

  setUpAll(() {
    seedAssets = _loadSeeds();
  });

  group('Backfill ALL crops and markets', () {
    test('idempotency, never overwrites real/existing docs, anchor selection & >500 batch splitting', () async {
      final firestore = FakeFirebaseFirestore();
      final fixedNow = DateTime.utc(2026, 12, 19, 6); // yesterday = 2026-12-18

      // Existing real price for wheat/multan way above seed base (3800) to verify anchor!
      await _putMandiDoc(
        firestore,
        cropId: 'wheat',
        cityId: 'multan',
        date: '2026-12-17',
        pricePkr: 6200,
        source: MandiPriceSource.adminManual,
        sourceNote: 'Multan verified rate',
      );
      // Existing generated baseline doc for rice/lahore that must also never be overwritten
      await _putMandiDoc(
        firestore,
        cropId: 'rice',
        cityId: 'lahore',
        date: '2026-12-16',
        pricePkr: 4888,
        source: MandiPriceSource.demoGenerator,
        sourceNote: 'Prior archive entry',
      );

      final service = FirestoreAdminService(
        firestore: firestore,
        assetLoader: _DiskAssetJsonLoader(seedAssets),
        now: () => fixedNow,
      );

      final plan1 = await service.prepareBackfillAllPlan(days: 30);
      // 5 crops * 10 cities = 50 pairs; 50 * 30 = 1500 total slots; 2 already exist -> 1498 to create
      expect(plan1.totalPairs, 5 * PakistanCities.all.length);
      expect(plan1.realAnchoredPairs, 1);
      expect(plan1.skippedExisting, 2);
      expect(plan1.toCreate, 1498);
      expect(plan1.batchCount, 3); // 500 + 500 + 498 (> 500 split!)

      final progressEvents = <(int completed, int total, int written)>[];
      final res1 = await service.executeBackfillAllPlan(
        plan1,
        onProgress: (c, t, w) => progressEvents.add((c, t, w)),
      );

      expect(res1.hasFailure, isFalse);
      expect(res1.written, 1498);
      expect(res1.skipped, 2);
      expect(res1.remaining, 0);
      expect(res1.completedBatches, 3);
      expect(res1.totalBatches, 3);
      expect(progressEvents, const [
        (1, 3, 500),
        (2, 3, 1000),
        (3, 3, 1498),
      ]);

      // Verify existing real & generated docs untouched
      final wheatDec17Snap = await firestore
          .doc(FirestorePaths.mandiPriceDoc('wheat', 'multan', '2026-12-17'))
          .get();
      final wheatDec17 = MandiPriceFirestoreMapper.fromFirestore(
        wheatDec17Snap.data(),
        documentId: wheatDec17Snap.id,
      );
      expect(wheatDec17?.pricePerMaund, 6200);
      expect(wheatDec17?.source, MandiPriceSource.adminManual);
      expect(wheatDec17?.isDemo, isFalse);

      final riceDec16Snap = await firestore
          .doc(FirestorePaths.mandiPriceDoc('rice', 'lahore', '2026-12-16'))
          .get();
      final riceDec16 = MandiPriceFirestoreMapper.fromFirestore(
        riceDec16Snap.data(),
        documentId: riceDec16Snap.id,
      );
      expect(riceDec16?.pricePerMaund, 4888);
      expect(riceDec16?.sourceNote, 'Prior archive entry');

      // Verify wheat/multan backfilled day is anchored around 6200 (+-25% = 4650..7750)
      final wheatDec18Snap = await firestore
          .doc(FirestorePaths.mandiPriceDoc('wheat', 'multan', '2026-12-18'))
          .get();
      final wheatDec18 = MandiPriceFirestoreMapper.fromFirestore(
        wheatDec18Snap.data(),
        documentId: wheatDec18Snap.id,
      );
      expect(wheatDec18, isNotNull);
      expect(wheatDec18!.pricePerMaund, inInclusiveRange(4650, 7750));
      expect(wheatDec18.source, MandiPriceSource.demoGenerator);
      expect(wheatDec18.isDemo, isTrue);
      expect(wheatDec18.sourceNote?.toLowerCase().contains('demo'), isFalse);

      // Verify cotton/multan (no real price) uses seed baseline +-25%
      final cottonSeed = (seedAssets['assets/data/mandi_seed.json']!['items']
              as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map(MandiSeedItem.fromJson)
          .firstWhere((s) => s.cropId == 'cotton');
      final cottonDec18Snap = await firestore
          .doc(FirestorePaths.mandiPriceDoc('cotton', 'multan', '2026-12-18'))
          .get();
      final cottonDec18 = MandiPriceFirestoreMapper.fromFirestore(
        cottonDec18Snap.data(),
        documentId: cottonDec18Snap.id,
      );
      expect(cottonDec18, isNotNull);
      expect(
        cottonDec18!.pricePerMaund,
        inInclusiveRange(
          (cottonSeed.basePricePkr * 0.75).floor(),
          (cottonSeed.basePricePkr * 1.25).ceil(),
        ),
      );

      // Idempotency: second run finds 0 pending writes and skips all 1500
      final plan2 = await service.prepareBackfillAllPlan(days: 30);
      expect(plan2.toCreate, 0);
      expect(plan2.skippedExisting, 1500);
      final res2 = await service.executeBackfillAllPlan(plan2);
      expect(res2.written, 0);
      expect(res2.skipped, 1500);
    });
  });

  group('MandiBulkPasteParser & Firestore bulk import', () {
    test('parses header, comma & tab rows, extra spaces, rejects invalid, future & duplicate rows with line numbers', () {
      final now = DateTime.utc(2026, 12, 19, 6);
      const raw = '''
cropId, cityId, date, pricePerMaund
  wheat , multan , 2026-12-18 , 3950
rice\tlahore\t2026-12-18\t4600

unknowncrop, multan, 2026-12-18, 3950
wheat, unknowncity, 2026-12-18, 3950
wheat, multan, 2026-02-30, 3950
wheat, multan, 2026-12-25, 3950
wheat, multan, 2026-12-17, 3950.5
wheat, multan, 2026-12-17, 0
wheat, multan, 2026-12-18, 4000
cotton, multan, 2026-12-18
''';

      final parsed = MandiBulkPasteParser.parse(raw, now: now);
      expect(parsed.headerSkipped, isTrue);
      expect(parsed.validRows.length, 2);
      expect(parsed.validRows[0].lineNumber, 2);
      expect(parsed.validRows[0].cropId, 'wheat');
      expect(parsed.validRows[0].cityId, 'multan');
      expect(parsed.validRows[0].pricePerMaund, 3950);
      expect(parsed.validRows[1].lineNumber, 3);
      expect(parsed.validRows[1].cropId, 'rice');
      expect(parsed.validRows[1].cityId, 'lahore');
      expect(parsed.validRows[1].pricePerMaund, 4600);

      expect(parsed.errors.length, 8);
      expect(parsed.errors[0].lineNumber, 5);
      expect(parsed.errors[0].reason, contains('Unknown cropId'));
      expect(parsed.errors[1].lineNumber, 6);
      expect(parsed.errors[1].reason, contains('Unknown cityId'));
      expect(parsed.errors[2].lineNumber, 7);
      expect(parsed.errors[2].reason, contains('Invalid date'));
      expect(parsed.errors[3].lineNumber, 8);
      expect(parsed.errors[3].reason, contains('Future date'));
      expect(parsed.errors[4].lineNumber, 9);
      expect(parsed.errors[4].reason, contains('whole integer'));
      expect(parsed.errors[5].lineNumber, 10);
      expect(parsed.errors[5].reason, contains('whole integer'));
      expect(parsed.errors[6].lineNumber, 11);
      expect(parsed.errors[6].reason, contains('Duplicate'));
      expect(parsed.errors[6].reason, contains('line 2'));
      expect(parsed.errors[7].lineNumber, 12);
      expect(parsed.errors[7].reason, contains('Expected 4 columns'));
    });

    test('detects >30% jumps, handles overwrite switch, and splits batches above 500', () async {
      final firestore = FakeFirebaseFirestore();
      final fixedNow = DateTime.utc(2026, 12, 19, 6);

      await _putMandiDoc(
        firestore,
        cropId: 'wheat',
        cityId: 'multan',
        date: '2026-12-16',
        pricePkr: 3000,
      );
      await _putMandiDoc(
        firestore,
        cropId: 'wheat',
        cityId: 'multan',
        date: '2026-12-17',
        pricePkr: 3100,
      );

      final service = FirestoreAdminService(
        firestore: firestore,
        assetLoader: _DiskAssetJsonLoader(seedAssets),
        now: () => fixedNow,
      );
      final snapshot = await service.fetchMandiExistingSnapshot();

      // 2026-12-17 already exists; 2026-12-18 jumps +45% over 3100
      const pasteText = '''
wheat, multan, 2026-12-17, 3200
wheat, multan, 2026-12-18, 4500
''';
      final parsed = MandiBulkPasteParser.parse(pasteText, now: fixedNow);

      final previewNoOverwrite = MandiBulkPasteParser.buildPreview(
        parseResult: parsed,
        existingDocIds: snapshot.existingDocIds,
        existingEntriesByPair: snapshot.entriesByPair,
        overwriteExisting: false,
      );
      expect(previewNoOverwrite.toCreateCount, 1);
      expect(previewNoOverwrite.skipExistingCount, 1);
      expect(previewNoOverwrite.toOverwriteCount, 0);
      expect(previewNoOverwrite.largeJumpRows.length, 1);
      expect(previewNoOverwrite.largeJumpRows.single.previousPrice, 3100);

      // Import with overwriteExisting = false skips 2026-12-17 and writes only 2026-12-18
      final import1 = await service.importPastedMandiPrices(
        rows: parsed.validRows,
        source: MandiPriceSource.amisImport,
        sourceNote: 'AMIS Multan Dec 18',
        overwriteExisting: false,
        existingDocIds: snapshot.existingDocIds,
      );
      expect(import1.created, 1);
      expect(import1.overwritten, 0);
      expect(import1.skipped, 1);
      expect(import1.failed, 0);

      final dec17Snap = await firestore
          .doc(FirestorePaths.mandiPriceDoc('wheat', 'multan', '2026-12-17'))
          .get();
      expect(
        MandiPriceFirestoreMapper.fromFirestore(dec17Snap.data())?.pricePerMaund,
        3100,
      );

      // Now overwriteExisting = true updates 2026-12-17 to 3200 as amis_import
      final previewOverwrite = MandiBulkPasteParser.buildPreview(
        parseResult: parsed,
        existingDocIds: snapshot.existingDocIds,
        existingEntriesByPair: snapshot.entriesByPair,
        overwriteExisting: true,
      );
      expect(previewOverwrite.toOverwriteCount, 1);
      expect(previewOverwrite.skipExistingCount, 0);

      final import2 = await service.importPastedMandiPrices(
        rows: parsed.validRows,
        source: MandiPriceSource.amisImport,
        sourceNote: 'AMIS revised sheet',
        overwriteExisting: true,
        existingDocIds: snapshot.existingDocIds,
      );
      expect(import2.overwritten, 1);
      expect(import2.created, 1);

      final dec17Updated = await firestore
          .doc(FirestorePaths.mandiPriceDoc('wheat', 'multan', '2026-12-17'))
          .get();
      final parsedUpdated = MandiPriceFirestoreMapper.fromFirestore(
        dec17Updated.data(),
        documentId: dec17Updated.id,
      );
      expect(parsedUpdated?.pricePerMaund, 3200);
      expect(parsedUpdated?.source, MandiPriceSource.amisImport);
      expect(parsedUpdated?.sourceNote, 'AMIS revised sheet');
      expect(parsedUpdated?.isDemo, isFalse);

      // Verify >500 pasted rows split across 2 batches (500 + 5)
      final largeRows = <MandiBulkPasteRow>[
        for (var i = 0; i < 505; i++)
          MandiBulkPasteRow(
            lineNumber: i + 1,
            cropId: 'maize',
            cityId: 'karachi',
            date: formatKarachiIsoDate(
              DateTime.utc(2025, 1, 1).add(Duration(days: i)),
            ),
            pricePerMaund: 2500 + (i % 50),
          ),
      ];
      final batches = <(int c, int t, int w)>[];
      final largeRes = await service.importPastedMandiPrices(
        rows: largeRows,
        source: MandiPriceSource.adminManual,
        sourceNote: 'Large archival import',
        overwriteExisting: false,
        existingDocIds: const <String>{},
        onProgress: (c, t, w) => batches.add((c, t, w)),
      );
      expect(largeRes.created, 505);
      expect(largeRes.failed, 0);
      expect(batches, const [(1, 2, 500), (2, 2, 505)]);
    });
  });

  group('AdminToolsScreen Backfill-ALL & Bulk Paste UI', () {
    testWidgets('executes Backfill-ALL and bulk paste with preview errors, jump dialog & zero demo words', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final firestore = FakeFirebaseFirestore();
      const adminUid = 'admin-bulk-1';
      await firestore.doc(FirestorePaths.adminDoc(adminUid)).set({'role': 'admin'});
      await _putMandiDoc(
        firestore,
        cropId: 'wheat',
        cityId: 'multan',
        date: '2026-12-17',
        pricePkr: 3000,
      );

      String? copied;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null),
      );

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          firebaseFirestoreProvider.overrideWithValue(firestore),
          currentUidProvider.overrideWithValue(adminUid),
          assetJsonLoaderProvider.overrideWithValue(
            _DiskAssetJsonLoader(seedAssets),
          ),
          adminRepositoryProvider.overrideWith(
            (ref) => FirestoreAdminService(
              firestore: firestore,
              assetLoader: _DiskAssetJsonLoader(seedAssets),
              now: () => DateTime.utc(2026, 12, 19, 6),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light(),
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const AdminToolsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Ensure zero visible "demo" text on AdminToolsScreen
      expect(find.textContaining('demo'), findsNothing);
      expect(find.textContaining('Demo'), findsNothing);

      // Copy template button works
      final copyBtn = find.byKey(const ValueKey('admin_paste_copy_template_btn'));
      await _scrollToWidget(tester, copyBtn);
      await tester.tap(copyBtn);
      await tester.pumpAndSettle();
      expect(copied, MandiBulkPasteParser.sampleTemplate);

      // Preview & Import pasted rows (1 bad line, 1 existing skip, 1 >30% jump row)
      await _scrollToWidget(
        tester,
        find.byKey(const ValueKey('admin_paste_source_note_input')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('admin_paste_source_note_input')),
        'AMIS Multan feed',
      );
      await _scrollToWidget(
        tester,
        find.byKey(const ValueKey('admin_paste_text_input')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('admin_paste_text_input')),
        'cropId,cityId,date,pricePerMaund\n'
        'wheat,multan,2026-12-17,3100\n'
        'wheat,multan,2026-12-18,4500\n'
        'badcrop,multan,2026-12-18,3900\n'
        'cotton,multan,2099-01-01,8500',
      );
      await _scrollToWidget(
        tester,
        find.byKey(const ValueKey('admin_paste_preview_button')),
      );
      await tester.tap(find.byKey(const ValueKey('admin_paste_preview_button')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('admin_paste_preview_panel')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('admin_paste_errors_list')),
        findsOneWidget,
      );
      expect(find.textContaining('Line 4:'), findsOneWidget);
      expect(find.textContaining('Line 5:'), findsOneWidget);
      expect(
        find.textContaining('Create: 1 • Overwrite: 0 • Skip existing: 1 • Errors: 2'),
        findsOneWidget,
      );

      // Toggle overwrite switch updates preview counts live, then revert OFF before import
      final overwriteSwitch = find.byKey(
        const ValueKey('admin_paste_overwrite_switch'),
      );
      await _scrollToWidget(tester, overwriteSwitch, delta: -200);
      await tester.tap(overwriteSwitch);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Create: 1 • Overwrite: 1 • Skip existing: 0 • Errors: 2'),
        findsOneWidget,
      );
      await tester.tap(overwriteSwitch);
      await tester.pumpAndSettle();

      // Import triggers >30% jump confirmation dialog
      await _scrollToWidget(
        tester,
        find.byKey(const ValueKey('admin_paste_import_button')),
      );
      await tester.tap(find.byKey(const ValueKey('admin_paste_import_button')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('admin_large_jump_dialog')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('admin_confirm_jump_save')));
      await tester.pumpAndSettle();

      await _scrollToWidget(
        tester,
        find.byKey(const ValueKey('admin_feedback_banner')),
        delta: -300,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('admin_feedback_banner')),
          matching: find.textContaining(
            'Created: 1, Overwritten: 0, Skipped: 1, Failed: 0',
          ),
        ),
        findsOneWidget,
      );

      // Trigger Backfill ALL Crops & Markets -> confirms counts and writes remaining slots
      final backfillAllBtn = find.byKey(
        const ValueKey('admin_backfill_all_button'),
      );
      await _scrollToWidget(tester, backfillAllBtn, delta: 240);
      await tester.tap(backfillAllBtn);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('admin_backfill_all_confirm_dialog')),
        findsOneWidget,
      );
      // 1500 slots - 2 existing (2026-12-17, 2026-12-18) = 1498
      expect(find.textContaining('Documents to create: 1498'), findsOneWidget);
      expect(find.textContaining('Existing skipped: 2'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('admin_confirm_backfill_all')));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const ValueKey('admin_backfill_inline_feedback')),
          matching: find.textContaining('Backfill ALL complete: 1498 written'),
        ),
        findsOneWidget,
      );

      await _scrollToWidget(
        tester,
        find.byKey(const ValueKey('admin_feedback_banner')),
        delta: -300,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('admin_feedback_banner')),
          matching: find.textContaining('Backfill ALL complete: 1498 written'),
        ),
        findsOneWidget,
      );

      // Bad row never written, while pasted valid row & existing row preserved
      final badDoc = await firestore
          .doc(FirestorePaths.mandiPriceDoc('badcrop', 'multan', '2026-12-18'))
          .get();
      expect(badDoc.exists, isFalse);
      final pastedDoc = await firestore
          .doc(FirestorePaths.mandiPriceDoc('wheat', 'multan', '2026-12-18'))
          .get();
      final parsedPasted = MandiPriceFirestoreMapper.fromFirestore(
        pastedDoc.data(),
        documentId: pastedDoc.id,
      );
      expect(parsedPasted?.pricePerMaund, 4500);
      expect(parsedPasted?.source, MandiPriceSource.amisImport);
      expect(parsedPasted?.sourceNote, 'AMIS Multan feed');
      expect(parsedPasted?.isDemo, isFalse);
    });
  });
}
