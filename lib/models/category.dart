enum CategoryKind { expense, income }

class Category {
  Category({
    required this.id,
    required this.name,
    required this.kind,
    required this.color,
    required this.icon,
    this.parentId,
    this.archived = false,
    this.sortOrder = 0,
  });

  final String id;
  final String name;
  final CategoryKind kind;
  final int color;
  final String icon;
  final String? parentId;
  final bool archived;
  final int sortOrder;

  Category copyWith({
    String? name,
    CategoryKind? kind,
    int? color,
    String? icon,
    String? parentId,
    bool? archived,
    int? sortOrder,
  }) =>
      Category(
        id: id,
        name: name ?? this.name,
        kind: kind ?? this.kind,
        color: color ?? this.color,
        icon: icon ?? this.icon,
        parentId: parentId ?? this.parentId,
        archived: archived ?? this.archived,
        sortOrder: sortOrder ?? this.sortOrder,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'kind': kind.name,
        'color': color,
        'icon': icon,
        'parent_id': parentId,
        'archived': archived ? 1 : 0,
        'sort_order': sortOrder,
      };

  factory Category.fromMap(Map<String, Object?> m) => Category(
        id: m['id']! as String,
        name: m['name']! as String,
        kind: CategoryKind.values.firstWhere((e) => e.name == m['kind']),
        color: (m['color']! as num).toInt(),
        icon: m['icon']! as String,
        parentId: m['parent_id'] as String?,
        archived: (m['archived'] as int? ?? 0) == 1,
        sortOrder: (m['sort_order'] as int? ?? 0),
      );
}
