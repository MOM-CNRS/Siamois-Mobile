import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables.dart';
import '../../../core/database/vocabulary_cache.dart';
import '../../auth/auth_repository.dart';
import 'project_entity_type.dart';

/// Rafraîchit en arrière-plan la configuration des formulaires (champs masqués
/// sur le terrain, ordre, obligatoires…) quand l'app est en ligne.
///
/// Les écrans lisent d'abord le cache SQLite (affichage immédiat, hors ligne
/// possible) ; ce rafraîchissement télécharge la version du serveur, remplace
/// le cache si elle diffère et prévient les écrans via [revision].
abstract final class FormConfigRefresher {
  /// Incrémenté à chaque configuration réellement modifiée dans le cache.
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  static const _minInterval = Duration(seconds: 20);
  static final Map<String, DateTime> _lastRun = {};
  static final Set<String> _running = {};

  /// Évite de relancer la même requête en boucle (réouvertures rapprochées).
  static bool _claim(String key) {
    if (_running.contains(key)) return false;
    final last = _lastRun[key];
    if (last != null && DateTime.now().difference(last) < _minInterval) {
      return false;
    }
    _running.add(key);
    return true;
  }

  static void _release(String key) {
    _running.remove(key);
    _lastRun[key] = DateTime.now();
  }

  static void _changed() => revision.value++;

  /// Formulaire projet ou document de l'organisation.
  static Future<void> refreshOrganisationForm({
    required AuthRepository auth,
    required AppDatabase db,
    required String type,
  }) async {
    final orgId = auth.primaryOrganizationId;
    if (orgId == null) return;
    final key = 'org|$orgId|$type';
    if (!_claim(key)) return;
    try {
      if (!await auth.canUseProjectsApi()) return;
      final body = type == FormCacheType.document
          ? await auth.fetchDocumentFormRaw(organizationId: orgId)
          : await auth.fetchProjectFormRaw(organizationId: orgId);
      final json = jsonEncode(body);
      final current =
          await db.findCachedForm(organisationId: orgId, type: type);
      if (current != null && current.contenu == json) return;
      await db.replaceForm(
        organisationId: orgId,
        type: type,
        contenuJson: json,
        ttlDays: 1,
      );
      _changed();
    } catch (e) {
      debugPrint('[Siamois] Rafraîchissement formulaire $type ignoré : $e');
    } finally {
      _release(key);
    }
  }

  /// Catalogue de types (UE, mobilier…) : celui du [projectId] ou, à défaut,
  /// tous les catalogues en cache qui contiennent [typeConceptId].
  static Future<void> refreshTypeCatalogs({
    required AuthRepository auth,
    required AppDatabase db,
    required ProjectTypeKind kind,
    String? projectId,
    int? typeConceptId,
  }) async {
    final orgId = auth.primaryOrganizationId;
    if (orgId == null) return;

    final projectIds = <String>{};
    if (projectId != null && projectId.trim().isNotEmpty) {
      projectIds.add(projectId.trim());
    } else {
      final prefix = 'TYPES|${kind.apiSegment}|';
      for (final row in await db.findFormsByTypePrefix(
        organisationId: orgId,
        prefix: prefix,
      )) {
        if (typeConceptId != null &&
            !ProjectEntityType.parseCatalog(db.decodeFormMap(row))
                .any((t) => t.typeConceptId == typeConceptId)) {
          continue;
        }
        projectIds.add(row.type.substring(prefix.length));
      }
    }

    for (final id in projectIds) {
      final key = 'types|$orgId|${kind.apiSegment}|$id';
      if (!_claim(key)) continue;
      try {
        if (!await auth.canUseProjectsApi()) return;
        final body = await auth.fetchProjectTypesRaw(projectId: id, kind: kind);
        final json = jsonEncode(body);
        final current = await db.findCachedForm(
          organisationId: orgId,
          type: FormCacheType.typeCatalog(kind.apiSegment, id),
        );
        if (current != null && current.contenu == json) continue;
        await VocabularyCache.saveCatalog(
          db,
          organisationId: orgId,
          kind: kind,
          projectId: id,
          body: body,
        );
        _changed();
      } catch (e) {
        debugPrint('[Siamois] Rafraîchissement types $id ignoré : $e');
      } finally {
        _release(key);
      }
    }
  }
}
