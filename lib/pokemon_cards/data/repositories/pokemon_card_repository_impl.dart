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
    final queryParameters = <String, dynamic>{
      'page': page,
      'pageSize': pageSize,
      'orderBy': 'name',
    };

    try {

      // Construir query combinando búsqueda y filtros
      final queryParts = <String>[];

      // Agregar query de búsqueda si existe
      if (searchQuery != null && searchQuery.isNotEmpty) {
        queryParts.add('name:$searchQuery*');
      }

      // Agregar filtros de tipos si existen
      if (typeFilters != null && typeFilters.isNotEmpty) {
        // Construir una query más conservadora y compatible con la API:
        // en lugar de 'types:(Grass OR Water)' usamos
        // 'types:Grass OR types:Water' (forma equivalente pero menos propensa a
        // producir errores en algunos endpoints/proxies).
        final typesQuery = typeFilters.map((t) => 'types:${t}').join(' OR ');
        queryParts.add(typesQuery);
      }

      // Combinar todas las partes del query
      if (queryParts.isNotEmpty) {
        queryParameters['q'] = queryParts.join(' ');
      }

      // Debug: print the final q parameter being sent so we can inspect requests in logs
      // ignore: avoid_print
      print('PokéTCG q=${queryParameters['q'] ?? ''} params: $queryParameters');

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
      // Log response details for debugging
      // ignore: avoid_print
      print('PokéTCG DioException status=${e.response?.statusCode} data=${e.response?.data} message=${e.message}');

      // If server returned 504 for types:(...) query, try a conservative fallback and retry once.
      if (e.response?.statusCode == 504 && queryParameters['q'] is String) {
        final originalQ = queryParameters['q'] as String;
        if (originalQ.contains('types:(') && typeFilters != null && typeFilters.isNotEmpty) {
          final fallbackQ = typeFilters.map((t) => 'types:${t}').join(' OR ');
          // ignore: avoid_print
          print('PokéTCG retrying with fallback q=$fallbackQ');

          queryParameters['q'] = fallbackQ;

          try {
            final retryResponse = await _dio.get<Map<String, dynamic>>(
              '$_baseUrl/cards',
              queryParameters: queryParameters,
            );

            if (retryResponse.statusCode == 200 && retryResponse.data != null) {
              final results = retryResponse.data!['data'] as List;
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
            }
          } on DioException catch (retryErr) {
            // ignore: avoid_print
            print('PokéTCG retry failed status=${retryErr.response?.statusCode} data=${retryErr.response?.data} message=${retryErr.message}');
            // fall through to throw below
          }
        }
      }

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
