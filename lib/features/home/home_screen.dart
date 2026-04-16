// lib/features/home/home_screen.dart

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/route_constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/todo_provider.dart';
import '../../providers/theme_provider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final token = context.read<AuthProvider>().authToken;
      if (token != null) context.read<TodoProvider>().loadTodos(authToken: token);
    });
  }

  String _getFormattedDate() {
    final now = DateTime.now();
    final days = ['Minggu', 'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu'];
    final months = [
      'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
      'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
    ];
    return '${days[now.weekday % 7]}, ${now.day} ${months[now.month - 1]} ${now.year}';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final user = context.watch<AuthProvider>().user;
    final provider = context.watch<TodoProvider>();
    final token = context.read<AuthProvider>().authToken ?? '';
    
    final total = provider.totalTodos;
    final done = provider.doneTodos;
    final pending = total - done;
    final donePercent = total == 0 ? 0.0 : (done / total);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 140,
            floating: true,
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              title: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_getFormattedDate(), style: TextStyle(color: const Color(0xFF880E4F).withOpacity(0.6), fontSize: 10, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text('Hey, ${user?.name.split(' ')[0] ?? 'User'}!', style: const TextStyle(color: Color(0xFF880E4F), fontWeight: FontWeight.w900, fontSize: 20)),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Circular Progress & Stats ──
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [colorScheme.primary, const Color(0xFFEC407A)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                      borderRadius: BorderRadius.circular(32),
                      boxShadow: [BoxShadow(color: colorScheme.primary.withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 10))],
                    ),
                    child: Row(
                      children: [
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(width: 80, height: 80, child: CircularProgressIndicator(value: donePercent, strokeWidth: 8, backgroundColor: Colors.white24, valueColor: const AlwaysStoppedAnimation<Color>(Colors.white))),
                            Text('${(donePercent * 100).toInt()}%', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                          ],
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Task Summary', style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500)),
                              const SizedBox(height: 4),
                              Text('$done Selesai / $pending Pending', style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 12),
                              LinearProgressIndicator(value: donePercent, minHeight: 4, backgroundColor: Colors.white24, valueColor: const AlwaysStoppedAnimation<Color>(Colors.white)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 32),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Daily Todo List', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF880E4F))),
                      TextButton(onPressed: () => context.go(RouteConstants.todos), child: const Text('View All')),
                    ],
                  ),
                  const SizedBox(height: 12),
                  
                  // ── Daily Todo List Preview ──
                  if (provider.status == TodoStatus.loading && provider.todos.isEmpty)
                    const Center(child: CircularProgressIndicator())
                  else if (provider.todos.isEmpty)
                    const Center(child: Padding(padding: EdgeInsets.all(20), child: Text('No tasks for today!')))
                  else
                    ...provider.todos.take(5).map((todo) => Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)]),
                      child: ListTile(
                        onTap: () => context.push(RouteConstants.todosDetail(todo.id)),
                        leading: Transform.scale(
                          scale: 1.2,
                          child: Checkbox(
                            value: todo.isDone,
                            shape: const CircleBorder(),
                            activeColor: colorScheme.primary,
                            onChanged: (v) => provider.editTodo(authToken: token, todoId: todo.id, title: todo.title, description: todo.description, isDone: v ?? false),
                          ),
                        ),
                        title: Text(todo.title, style: TextStyle(fontWeight: FontWeight.w700, decoration: todo.isDone ? TextDecoration.lineThrough : null, color: todo.isDone ? Colors.grey : Colors.black87)),
                        subtitle: Text(todo.description, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                    )),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
