import 'package:equatable/equatable.dart';

class PokemonCard extends Equatable {
  const PokemonCard({
    required this.id,
    required this.name,
    required this.imageUrl,
    this.hp,
    this.supertype,
    this.types,
    this.rarity,
    this.set,
  });

  final String id;
  final String name;
  final String imageUrl;
  final String? hp;
  final String? supertype;
  final List<String>? types;
  final String? rarity;
  final String? set;

  @override
  List<Object?> get props => [
    id,
    name,
    imageUrl,
    hp,
    supertype,
    types,
    rarity,
    set,
  ];

  /// Convierte la entidad a JSON para caché
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'imageUrl': imageUrl,
      'hp': hp,
      'supertype': supertype,
      'types': types,
      'rarity': rarity,
      'set': set,
    };
  }

  /// Crea una entidad desde JSON
  factory PokemonCard.fromJson(Map<String, dynamic> json) {
    return PokemonCard(
      id: json['id'] as String,
      name: json['name'] as String,
      imageUrl: json['imageUrl'] as String,
      hp: json['hp'] as String?,
      supertype: json['supertype'] as String?,
      types: (json['types'] as List<dynamic>?)?.cast<String>(),
      rarity: json['rarity'] as String?,
      set: json['set'] as String?,
    );
  }
}
