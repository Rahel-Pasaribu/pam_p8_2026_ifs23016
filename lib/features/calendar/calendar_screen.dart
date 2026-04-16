// lib/features/calendar/calendar_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../providers/auth_provider.dart';
import '../../providers/todo_provider.dart';
import '../../core/constants/route_constants.dart';
import '../../shared/widgets/loading_widget.dart';
import '../../shared/widgets/error_widget.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _selectedDay = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadTodos());
  }

  void _loadTodos() {
    final token = context.read<AuthProvider>().authToken;
    if (token != null) context.read<TodoProvider>().loadTodos(authToken: token);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TodoProvider>();
    final colorScheme = Theme.of(context).colorScheme;

    // Filter todos by selected date (based on createdAt)
    final filteredTodos = provider.todos.where((todo) {
      try {
        final date = DateTime.parse(todo.createdAt);
        return date.year == _selectedDay.year &&
               date.month == _selectedDay.month &&
               date.day == _selectedDay.day;
      } catch (_) {
        return false; // Handle invalid date format
      }
    }).toList();

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text('Calendar', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Color(0xFF880E4F))),
            ),
            
            // ── Modern Horizontal Calendar ──
            Container(
              height: 100,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: 30, // Show 30 days
                itemBuilder: (context, index) {
                  final date = DateTime.now().add(Duration(days: index - 15));
                  final isSelected = date.day == _selectedDay.day && 
                                     date.month == _selectedDay.month && 
                                     date.year == _selectedDay.year;
                  
                  return GestureDetector(
                    onTap: () => setState(() => _selectedDay = date),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: 60,
                      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                      decoration: BoxDecoration(
                        color: isSelected ? colorScheme.primary : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [if (isSelected) BoxShadow(color: colorScheme.primary.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5))],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab'][date.weekday % 7],
                            style: TextStyle(color: isSelected ? Colors.white70 : Colors.grey, fontSize: 12)),
                          const SizedBox(height: 4),
                          Text('${date.day}', 
                            style: TextStyle(color: isSelected ? Colors.white : Colors.black87, fontSize: 18, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            const Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, 10),
              child: Text('Tasks for Selected Day', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF880E4F))),
            ),

            // ── Tasks List (with Loading/Error states) ──
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async => _loadTodos(),
                child: _buildTaskList(provider, filteredTodos, colorScheme),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTaskList(TodoProvider provider, List filteredTodos, ColorScheme colorScheme) {
    if (provider.status == TodoStatus.loading && provider.todos.isEmpty) {
      return const LoadingWidget();
    }
    if (provider.status == TodoStatus.error) {
      return AppErrorWidget(message: provider.errorMessage, onRetry: _loadTodos);
    }
    if (filteredTodos.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.event_busy_rounded, size: 64, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            const Text('Tidak ada tugas untuk hari ini', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: filteredTodos.length,
      itemBuilder: (context, i) {
        final todo = filteredTodos[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
          child: ListTile(
            onTap: () => context.push(RouteConstants.todosDetail(todo.id)),
            leading: CircleAvatar(
              backgroundColor: todo.isDone ? Colors.green.withOpacity(0.1) : colorScheme.primary.withOpacity(0.1),
              child: Icon(todo.isDone ? Icons.check_rounded : Icons.radio_button_unchecked, color: todo.isDone ? Colors.green : colorScheme.primary),
            ),
            title: Text(todo.title, style: TextStyle(fontWeight: FontWeight.w700, decoration: todo.isDone ? TextDecoration.lineThrough : null)),
            subtitle: Text(todo.description, maxLines: 1),
            trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 12),
          ),
        );
      },
    );
  }
}
