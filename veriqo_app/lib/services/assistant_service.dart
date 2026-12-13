import 'package:veriqo_app/models/product.dart';
import 'package:veriqo_app/services/api_client.dart';
import 'package:veriqo_app/services/api_config.dart';

/// Message model for the Veriqo Assistant chat session.
class AssistantMessage {
  const AssistantMessage({
    required this.id,
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.suggestedProductIds = const [],
    this.aspectFocus,
    this.provider = 'local_demo',
  });

  final String id;
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final List<String> suggestedProductIds;
  final String? aspectFocus;
  final String provider;
}

/// Veriqo Shopping Assistant service.
/// Queries Flask `POST /api/v1/assistant` when connected, and falls back
/// explicitly to local demonstration retrieval in Offline Demo Mode.
class AssistantService {
  AssistantService({ApiClient? apiClient}) : _api = apiClient;

  final ApiClient? _api;

  Future<AssistantMessage> getResponse({
    required String prompt,
    required List<Product> catalogue,
    required Set<String> savedIds,
    required Map<ProductCategory, Map<String, double>> aspectWeights,
    String? accessToken,
    bool preferBackend = false,
  }) async {
    if (preferBackend) {
      try {
        final client = _api ?? ApiClient();
        final res = await client.post(
          ApiConfig.assistantEndpoint,
          accessToken: accessToken,
          body: {'query': prompt},
        );
        final data = res['data'] as Map<String, dynamic>? ?? const {};
        final suggested = (data['suggested_products'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map((p) => p['id']?.toString() ?? '')
            .where((id) => id.isNotEmpty)
            .toList();
        final aspects = (data['detected_aspects'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toList();

        return AssistantMessage(
          id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
          text: data['answer'] as String? ?? 'No response returned.',
          isUser: false,
          timestamp: DateTime.now(),
          suggestedProductIds: suggested,
          aspectFocus: aspects.isNotEmpty ? aspects.first : null,
          provider: data['provider'] as String? ?? 'grounded_retrieval_v1',
        );
      } catch (_) {
        // Fall back cleanly to local retrieval if backend is temporarily unreachable
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 300));
    final lower = prompt.toLowerCase();

    if (lower.contains('saved') ||
        lower.contains('wishlist') ||
        lower.contains('bookmark')) {
      if (savedIds.isEmpty) {
        return AssistantMessage(
          id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
          text:
              'You currently do not have any saved products. Tap the bookmark icon on any product card to save it.',
          isUser: false,
          timestamp: DateTime.now(),
        );
      }
      final saved = catalogue.where((p) => savedIds.contains(p.id)).toList();
      final names = saved
          .map((p) => '${p.name} (${p.formattedDemoPriceInr})')
          .join('\n• ');
      return AssistantMessage(
        id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
        text: 'Here are the products currently in your saved list:\n\n• $names',
        isUser: false,
        timestamp: DateTime.now(),
        suggestedProductIds: saved.map((p) => p.id).toList(),
      );
    }

    if (lower.contains('battery') ||
        lower.contains('charge') ||
        lower.contains('endurance')) {
      final scored = catalogue
          .where((p) => p.sentimentFor('battery') != null)
          .map((p) => MapEntry(p, p.sentimentFor('battery')!.scoreOutOf100))
          .toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final top = scored.take(3).map((e) => e.key).toList();
      return AssistantMessage(
        id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
        text:
            'Grounded in available battery aspect sentiment:\n\n'
            '${top.asMap().entries.map((e) => '${e.key + 1}. ${e.value.name} (${e.value.category.label}): ${(e.value.sentimentFor('battery')?.positiveShare ?? 0) * 100 ~/ 1}% positive battery mentions').join('\n')}',
        isUser: false,
        timestamp: DateTime.now(),
        suggestedProductIds: top.map((p) => p.id).toList(),
        aspectFocus: 'battery',
      );
    }

    if (lower.contains('camera') ||
        lower.contains('photo') ||
        lower.contains('video')) {
      final phones = catalogue
          .where((p) => p.category == ProductCategory.smartphones)
          .map(
            (p) => MapEntry(p, p.sentimentFor('camera')?.scoreOutOf100 ?? 0.0),
          )
          .toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final top = phones.take(2).map((e) => e.key).toList();
      return AssistantMessage(
        id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
        text: top.isEmpty
            ? 'No smartphone camera evidence is currently loaded.'
            : 'Based on camera-specific aspect review evidence:\n\n'
                '• ${top[0].name}: ${(top[0].sentimentFor('camera')?.positiveShare ?? 0) * 100 ~/ 1}% positive camera mentions\n'
                '• ${top.length > 1 ? "${top[1].name}: ${(top[1].sentimentFor('camera')?.positiveShare ?? 0) * 100 ~/ 1}% positive camera mentions" : ""}',
        isUser: false,
        timestamp: DateTime.now(),
        suggestedProductIds: top.map((p) => p.id).toList(),
        aspectFocus: 'camera',
      );
    }

    return AssistantMessage(
      id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
      text:
          'Veriqo Assistant (Local Demo Mode):\n\n'
          'Sign in with the Flask backend for full multi-category ML-backed search across phones, audio, watches, laptops, and skincare (including white cast, hydration, and budget queries).',
      isUser: false,
      timestamp: DateTime.now(),
      suggestedProductIds: catalogue.take(2).map((p) => p.id).toList(),
    );
  }
}
