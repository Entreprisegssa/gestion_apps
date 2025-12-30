import 'package:flutter/material.dart';

// 🎯 ÉNUMÉRATION DES TYPES D'UTILISATEURS
enum UserType {
  classique,
  premium,
  yedie,
}

// 🎯 CONFIGURATION DES TYPES
class UserTypeConfig {
  final String label;
  final String shortLabel;
  final Color primaryColor;
  final Color lightColor;
  final IconData icon;
  final List<Color> gradientColors;

  const UserTypeConfig({
    required this.label,
    required this.shortLabel,
    required this.primaryColor,
    required this.lightColor,
    required this.icon,
    required this.gradientColors,
  });

  static const Map<UserType, UserTypeConfig> configs = {
    UserType.classique: UserTypeConfig(
      label: 'Commodities 1',
      shortLabel: 'COM1',
      primaryColor: Color(0xFF4CAF50),
      lightColor: Color(0xFFE8F5E8),
      icon: Icons.business_center,
      gradientColors: [Color(0xFF4CAF50), Color(0xFF66BB6A)],
    ),
    UserType.premium: UserTypeConfig(
      label: 'Commodities 2',
      shortLabel: 'COM2',
      primaryColor: Color(0xFFFF9800),
      lightColor: Color(0xFFFFF3E0),
      icon: Icons.star_rounded,
      gradientColors: [Color(0xFFFF9800), Color(0xFFFFB74D)],
    ),
    UserType.yedie: UserTypeConfig(
      label: 'Yédié',
      shortLabel: 'YED',
      primaryColor: Color(0xFF37474F),
      lightColor: Color(0xFFF5F5F6),
      icon: Icons.diamond_rounded,
      gradientColors: [Color(0xFF37474F), Color(0xFF546E7A)],
    ),
  };

  static UserType fromString(String? userTypeString) {
    if (userTypeString == null || userTypeString.isEmpty) {
      return UserType.classique;
    }

    switch (userTypeString.trim().toLowerCase()) {
      case 'classique':
      case 'commodities 1':
      case 'com1':
        return UserType.classique;
      case 'premium':
      case 'commodities 2':
      case 'com2':
        return UserType.premium;
      case 'yédié':
      case 'yedie':
      case 'yed':
        return UserType.yedie;
      default:
        return UserType.classique;
    }
  }
}

class ModelSelecteurUtilisateur extends StatefulWidget {
  final String nom;
  final Widget? avatar;
  final String? photoUrl;
  final String? telephone;
  final String? ville;
  final bool isSelected;
  final bool isDisabled;
  final VoidCallback onTap;
  final double width;
  final double height;
  final String? userTypeString;
  final bool estEnLigne;

  const ModelSelecteurUtilisateur({
    Key? key,
    required this.nom,
    this.avatar,
    this.photoUrl,
    this.telephone,
    this.ville,
    required this.isSelected,
    required this.onTap,
    this.isDisabled = false,
    this.width = 140,
    this.height = 140,
    this.userTypeString,
    this.estEnLigne = true,
  }) : super(key: key);

  @override
  State<ModelSelecteurUtilisateur> createState() =>
      _ModelSelecteurUtilisateurState();
}

class _ModelSelecteurUtilisateurState extends State<ModelSelecteurUtilisateur>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.97,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) {
    if (!widget.isDisabled) {
      setState(() => _isPressed = true);
      _animationController.forward();
    }
  }

  void _onTapUp(TapUpDetails details) {
    setState(() => _isPressed = false);
    _animationController.reverse();
    if (!widget.isDisabled) {
      widget.onTap();
    }
  }

  void _onTapCancel() {
    setState(() => _isPressed = false);
    _animationController.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final UserType actualUserType = UserTypeConfig.fromString(widget.userTypeString);
    final config = UserTypeConfig.configs[actualUserType]!;

    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: GestureDetector(
            onTapDown: _onTapDown,
            onTapUp: _onTapUp,
            onTapCancel: _onTapCancel,
            child: Opacity(
              opacity: widget.isDisabled ? 0.5 : 1.0,
              child: Container(
                width: widget.width,
                height: widget.height,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: widget.isSelected
                        ? config.primaryColor
                        : _isPressed
                            ? config.primaryColor.withOpacity(0.5)
                            : Colors.grey.withOpacity(0.2),
                    width: widget.isSelected ? 2 : 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: widget.isSelected
                          ? config.primaryColor.withOpacity(0.2)
                          : Colors.black.withOpacity(0.08),
                      blurRadius: widget.isSelected ? 15 : 8,
                      spreadRadius: widget.isSelected ? 1 : 0,
                      offset: Offset(0, widget.isSelected ? 6 : 3),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Avatar avec indicateur en ligne
                      Stack(
                        children: [
                          Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: config.gradientColors,
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                            padding: const EdgeInsets.all(2),
                            child: Container(
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                              ),
                              child: ClipOval(
                                child: _buildAvatar(config),
                              ),
                            ),
                          ),
                          // Indicateur en ligne
                          if (widget.estEnLigne)
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: Container(
                                width: 14,
                                height: 14,
                                decoration: BoxDecoration(
                                  color: Colors.green,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 2),
                                ),
                              ),
                            ),
                        ],
                      ),
                      
                      const SizedBox(height: 8),
                      
                      // Nom
                      Text(
                        widget.nom,
                        style: TextStyle(
                          color: Colors.grey[800],
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                      ),
                      
                      // Téléphone et ville
                      if (widget.telephone != null || widget.ville != null) ...[
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (widget.telephone != null) ...[
                              Icon(
                                Icons.phone,
                                size: 10,
                                color: Colors.grey[600],
                              ),
                              const SizedBox(width: 2),
                              Flexible(
                                child: Text(
                                  widget.telephone!,
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 9,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                            if (widget.telephone != null && widget.ville != null)
                              const Text(' • ', style: TextStyle(color: Colors.grey, fontSize: 8)),
                            if (widget.ville != null) ...[
                              Flexible(
                                child: Text(
                                  widget.ville!,
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 9,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                      
                      // Checkbox
                      const SizedBox(height: 8),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: widget.isSelected
                              ? LinearGradient(
                                  colors: config.gradientColors,
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                )
                              : null,
                          color: widget.isSelected ? null : Colors.grey[100],
                          border: Border.all(
                            color: widget.isSelected ? Colors.transparent : Colors.grey.shade300,
                            width: 1.5,
                          ),
                        ),
                        child: widget.isSelected
                            ? const Icon(
                                Icons.check_rounded,
                                color: Colors.white,
                                size: 14,
                              )
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAvatar(UserTypeConfig config) {
    if (widget.avatar != null) {
      return widget.avatar!;
    }

    if (widget.photoUrl != null && widget.photoUrl!.isNotEmpty) {
      return Image.network(
        widget.photoUrl!,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) =>
            _buildDefaultAvatar(config),
      );
    }

    return _buildDefaultAvatar(config);
  }

  Widget _buildDefaultAvatar(UserTypeConfig config) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: config.lightColor,
      child: Icon(
        Icons.person_rounded,
        color: config.primaryColor,
        size: 24,
      ),
    );
  }
}