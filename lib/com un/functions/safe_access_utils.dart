// safe_access_utils.dart

/// Accède à une valeur dans un Map de manière sécurisée à travers une chaîne de clés
/// Retourne null si n'importe quelle clé dans le chemin n'existe pas
T? safeAccess<T>(dynamic obj, List<dynamic> keys) {
  if (obj == null) return null;
  
  dynamic current = obj;
  for (final key in keys) {
    if (current is! Map) return null;
    
    if (!current.containsKey(key)) return null;
    current = current[key];
    
    if (current == null) return null;
  }
  
  return current is T ? current : null;
}

/// Met à jour une valeur imbriquée dans un Map, en créant la structure si nécessaire
void safeUpdate(Map<dynamic, dynamic> map, List<dynamic> keys, dynamic value) {
  if (keys.isEmpty) return;
  
  Map<dynamic, dynamic> current = map;
  for (int i = 0; i < keys.length - 1; i++) {
    final key = keys[i];
    
    if (!current.containsKey(key) || current[key] is! Map) {
      current[key] = <dynamic, dynamic>{};
    }
    current = current[key] as Map<dynamic, dynamic>;
  }
  
  current[keys.last] = value;
}

/// Extension pour simplifier l'accès aux valeurs d'un Map
extension SafeMapExtension<K, V> on Map<K, V>? {
  /// Accès sécurisé à une valeur
  V? getSafe(K key) {
    final map = this;
    if (map == null) return null;
    return map[key];
  }
  
  /// Accès sécurisé avec conversion de type
  T? getSafeAs<T>(K key) {
    final map = this;
    if (map == null) return null;
    final value = map[key];
    return value is T ? value : null;
  }
  
  /// Accès sécurisé récursif
  dynamic deepGet(List<K> keys) {
    if (keys.isEmpty) return this;
    
    dynamic current = this;
    for (final key in keys) {
      if (current == null) return null;
      if (current is! Map<dynamic, dynamic>) return null;
      current = current[key];
    }
    
    return current;
  }
}

/// Extension pour convertir en sécurité des valeurs dynamiques en double
extension SafeDoubleExtension on dynamic {
  /// Convertit une valeur en double de manière sécurisée
  double toDoubleOrZero() {
    if (this == null) return 0.0;
    if (this is double) return this as double;
    if (this is int) return (this as int).toDouble();
    if (this is String) {
      try {
        return double.parse(this as String);
      } catch (_) {
        return 0.0;
      }
    }
    return 0.0;
  }
}