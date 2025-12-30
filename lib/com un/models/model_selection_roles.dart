import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';

class ModelSectionRoles extends StatefulWidget {
  final String title;
  final List<String> roles;
  final List<String> selectedRoles;
  final Function(List<String>) onRolesChanged;
  final Color backgroundColor;
  final Color textColor;

  const ModelSectionRoles({
    Key? key,
    required this.title,
    required this.roles,
    required this.selectedRoles,
    required this.onRolesChanged,
    this.backgroundColor = Colors.green,
    this.textColor = Colors.white,
  }) : super(key: key);

  @override
  State<ModelSectionRoles> createState() => _ModelSectionRolesState();
}

class _ModelSectionRolesState extends State<ModelSectionRoles> {
  late List<String> _selectedRoles;

  @override
  void initState() {
    super.initState();
    _selectedRoles = List.from(widget.selectedRoles);
  }

  @override
  void didUpdateWidget(ModelSectionRoles oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Synchroniser l'état interne lorsque les props changent
    if (oldWidget.selectedRoles != widget.selectedRoles) {
      _selectedRoles = List.from(widget.selectedRoles);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête de la section
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: widget.backgroundColor,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(7),
                topRight: Radius.circular(7),
              ),
            ),
            width: double.infinity,
            child: Text(
              widget.title,
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
          
          // Liste des rôles
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: widget.roles.map((role) => _buildRoleCheckbox(role)).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoleCheckbox(String role) {
    final isSelected = _selectedRoles.contains(role);
    
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              setState(() {
                if (isSelected) {
                  _selectedRoles.remove(role);
                } else {
                  _selectedRoles.add(role);
                }
                widget.onRolesChanged(List.from(_selectedRoles));
              });
            },
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: isSelected ? AppColors.orange : Colors.grey.shade400,
                  width: 2,
                ),
                color: isSelected ? AppColors.orange : Colors.white,
              ),
              child: isSelected
                  ? Icon(
                      Icons.check,
                      size: 16,
                      color: Colors.white,
                    )
                  : null,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            role,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}