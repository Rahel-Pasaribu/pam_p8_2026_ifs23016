// lib/shared/widgets/bottom_nav_widget.dart

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/route_constants.dart';

class BottomNavWidget extends StatelessWidget {
  const BottomNavWidget({super.key, required this.child});

  final StatefulNavigationShell child;

  @override
  Widget build(BuildContext context) {
    return BottomAppBar(
      height: 70,
      color: Colors.white,
      shape: const CircularNotchedRectangle(),
      notchMargin: 8,
      child: Row(
        mainAxisSize: MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: <Widget>[
          _navItem(0, Icons.home_rounded),
          _navItem(1, Icons.task_rounded),
          const SizedBox(width: 48), // Space for FAB
          _navItem(2, Icons.calendar_month_rounded),
          _navItem(3, Icons.person_rounded),
        ],
      ),
    );
  }

  Widget _navItem(int index, IconData icon) {
    final isSelected = child.currentIndex == index;
    return IconButton(
      icon: Icon(icon, color: isSelected ? const Color(0xFFF06292) : Colors.grey.shade400, size: 28),
      onPressed: () => child.goBranch(index),
    );
  }
}
