// Fichier: lib/providers/refresh_provider.dart

import 'package:flutter/material.dart';

class RefreshProvider extends ChangeNotifier {
  DateTime _lastRefresh = DateTime.now();
  bool _isRefreshing = false;
  
  DateTime get lastRefresh => _lastRefresh;
  bool get isRefreshing => _isRefreshing;
  
  // Méthode pour démarrer le rafraîchissement
  void startRefresh() {
    _isRefreshing = true;
    notifyListeners();
  }
  
  // Méthode pour terminer le rafraîchissement
  void endRefresh() {
    _isRefreshing = false;
    _lastRefresh = DateTime.now();
    notifyListeners();
  }
  
  // Méthode pour exécuter un refresh complet
  Future<void> refresh() async {
    if (_isRefreshing) return;
    
    startRefresh();
    
    try {
      // Un délai artificiel pour donner le temps aux écrans de réagir
      await Future.delayed(Duration(milliseconds: 300));
    } finally {
      endRefresh();
    }
  }
}