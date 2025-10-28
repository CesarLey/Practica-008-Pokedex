import 'package:hive_flutter/hive_flutter.dart';
import 'package:pokecard_dex/pokemon_cards/domain/entities/pokemon_card.dart';

/// Servicio de caché para almacenar cartas Pokémon localmente
class CacheService {
  static const String _cardsBoxName = 'pokemon_cards_cache';
  static const String _timestampBoxName = 'cache_timestamps';
  static const Duration _cacheExpiration = Duration(hours: 1);

  Box<Map<dynamic, dynamic>>? _cardsBox;
  Box<int>? _timestampBox;

  /// Inicializa Hive y abre las cajas de caché
  Future<void> init() async {
    await Hive.initFlutter();
    _cardsBox = await Hive.openBox<Map<dynamic, dynamic>>(_cardsBoxName);
    _timestampBox = await Hive.openBox<int>(_timestampBoxName);
  }

  /// Genera una clave única para cada consulta
  String _generateKey({
    required int page,
    String? searchQuery,
    Set<String>? typeFilters,
  }) {
    final filters = typeFilters?.toList()?..sort();
    return 'page_${page}_search_${searchQuery ?? ''}_filters_${filters?.join('_') ?? ''}';
  }

  /// Guarda cartas en caché
  Future<void> cacheCards({
    required int page,
    required List<PokemonCard> cards,
    String? searchQuery,
    Set<String>? typeFilters,
  }) async {
    if (_cardsBox == null || _timestampBox == null) return;

    final key = _generateKey(
      page: page,
      searchQuery: searchQuery,
      typeFilters: typeFilters,
    );

    // Convertir cartas a Map para almacenar
    final cardsData = cards.map((card) => card.toJson()).toList();

    await _cardsBox!.put(key, {'cards': cardsData});
    await _timestampBox!.put(
      key.hashCode,
      DateTime.now().millisecondsSinceEpoch,
    );
  }

  /// Obtiene cartas del caché si están disponibles y no han expirado
  Future<List<PokemonCard>?> getCachedCards({
    required int page,
    String? searchQuery,
    Set<String>? typeFilters,
  }) async {
    if (_cardsBox == null || _timestampBox == null) return null;

    final key = _generateKey(
      page: page,
      searchQuery: searchQuery,
      typeFilters: typeFilters,
    );

    // Verificar si el caché ha expirado
    final timestamp = _timestampBox!.get(key.hashCode);
    if (timestamp == null) return null;

    final cacheTime = DateTime.fromMillisecondsSinceEpoch(timestamp);
    final now = DateTime.now();

    if (now.difference(cacheTime) > _cacheExpiration) {
      // Caché expirado, eliminarlo
      await _cardsBox!.delete(key);
      await _timestampBox!.delete(key.hashCode);
      return null;
    }

    // Obtener datos del caché
    final data = _cardsBox!.get(key);
    if (data == null) return null;

    final cardsData = data['cards'] as List;
    return cardsData
        .map(
          (cardJson) => PokemonCard.fromJson(cardJson as Map<String, dynamic>),
        )
        .toList();
  }

  /// Guarda una carta individual en caché (para detalle)
  Future<void> cacheCardDetail(PokemonCard card) async {
    if (_cardsBox == null || _timestampBox == null) return;

    final key = 'card_detail_${card.id}';
    await _cardsBox!.put(key, card.toJson());
    await _timestampBox!.put(
      key.hashCode,
      DateTime.now().millisecondsSinceEpoch,
    );
  }

  /// Obtiene una carta individual del caché
  Future<PokemonCard?> getCachedCardDetail(String id) async {
    if (_cardsBox == null || _timestampBox == null) return null;

    final key = 'card_detail_$id';

    // Verificar si el caché ha expirado
    final timestamp = _timestampBox!.get(key.hashCode);
    if (timestamp == null) return null;

    final cacheTime = DateTime.fromMillisecondsSinceEpoch(timestamp);
    final now = DateTime.now();

    if (now.difference(cacheTime) > _cacheExpiration) {
      await _cardsBox!.delete(key);
      await _timestampBox!.delete(key.hashCode);
      return null;
    }

    // Obtener datos del caché
    final data = _cardsBox!.get(key);
    if (data == null) return null;

    return PokemonCard.fromJson(data as Map<String, dynamic>);
  }

  /// Limpia todo el caché
  Future<void> clearCache() async {
    await _cardsBox?.clear();
    await _timestampBox?.clear();
  }

  /// Cierra las cajas de Hive
  Future<void> close() async {
    await _cardsBox?.close();
    await _timestampBox?.close();
  }
}
