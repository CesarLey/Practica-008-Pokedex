import 'package:dio/dio.dart';
import 'package:pokecard_dex/pokemon_cards/data/cache/cache_service.dart';
import 'package:pokecard_dex/pokemon_cards/data/models/pokemon_card_model.dart';
import 'package:pokecard_dex/pokemon_cards/domain/entities/pokemon_card.dart';
import 'package:pokecard_dex/pokemon_cards/domain/repositories/pokemon_card_repository.dart';

class PokemonCardRepositoryImpl implements PokemonCardRepository {
  PokemonCardRepositoryImpl({
    Dio? dio,
    CacheService? cacheService,
  }) : _dio = dio ?? Dio(),
       _cacheService = cacheService ?? CacheService();

  final Dio _dio;
  final CacheService _cacheService;
  final String _baseUrl = 'https://api.pokemontcg.io/v2';

  @override
  Future<List<PokemonCard>> getCards({
    required int page,
    int pageSize = 20,
    String? searchQuery,
    Set<String>? typeFilters,
  }) async {
    // Intentar obtener del caché primero
    final cachedCards = await _cacheService.getCachedCards(
      page: page,
      searchQuery: searchQuery,
      typeFilters: typeFilters,
    );

    if (cachedCards != null && cachedCards.isNotEmpty) {
      return cachedCards;
    }

    // Si no hay caché, hacer petición a la API
    try {
      final queryParameters = <String, dynamic>{
        'page': page,
        'pageSize': pageSize,
        'orderBy': 'name',
      };

      // Construir query combinando búsqueda y filtros
      final queryParts = <String>[];

      // Agregar query de búsqueda si existe
      if (searchQuery != null && searchQuery.isNotEmpty) {
        queryParts.add('name:$searchQuery*');
      }

      // Agregar filtros de tipos si existen
      if (typeFilters != null && typeFilters.isNotEmpty) {
        final typesQuery = typeFilters.map((t) => t.toLowerCase()).join(' OR ');
        queryParts.add('types:($typesQuery)');
      }

      // Combinar todas las partes del query
      if (queryParts.isNotEmpty) {
        queryParameters['q'] = queryParts.join(' ');
      }

      final response = await _dio.get<Map<String, dynamic>>(
        '$_baseUrl/cards',
        queryParameters: queryParameters,
      );

      if (response.statusCode == 200 && response.data != null) {
        final results = response.data!['data'] as List;
        final cards = results
            .map(
              (cardData) => PokemonCardModel.fromJson(
                cardData as Map<String, dynamic>,
              ).toEntity(),
            )
            .toList();

        // Guardar en caché
        await _cacheService.cacheCards(
          page: page,
          cards: cards,
          searchQuery: searchQuery,
          typeFilters: typeFilters,
        );

        return cards;
      } else {
        throw Exception('Failed to load Pokémon cards');
      }
    } on DioException catch (e) {
      throw Exception('Failed to load Pokémon cards: ${e.message}');
    }
  }

  @override
  Future<PokemonCard> getCardById(String id) async {
    // Intentar obtener del caché primero
    final cachedCard = await _cacheService.getCachedCardDetail(id);
    if (cachedCard != null) {
      return cachedCard;
    }

    // Si no hay caché, hacer petición a la API
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '$_baseUrl/cards/$id',
      );

      if (response.statusCode == 200 && response.data != null) {
        final cardData = response.data!['data'] as Map<String, dynamic>;
        final card = PokemonCardModel.fromJson(cardData).toEntity();

        // Guardar en caché
        await _cacheService.cacheCardDetail(card);

        return card;
      } else {
        throw Exception('Failed to load Pokémon card detail');
      }
    } on DioException catch (e) {
      throw Exception('Failed to load Pokémon card detail: ${e.message}');
    }
  }
}
