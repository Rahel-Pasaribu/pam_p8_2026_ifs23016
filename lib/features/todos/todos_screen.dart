// lib/features/todos/todos_screen.dart

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/route_constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/todo_provider.dart';
import '../../shared/widgets/app_snackbar.dart';
import '../../shared/widgets/error_widget.dart';
import '../../shared/widgets/loading_widget.dart';

class TodosScreen extends StatefulWidget {
  const TodosScreen({super.key});

  @override
  State<TodosScreen> createState() => _TodosScreenState();
}

class _TodosScreenState extends State<TodosScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _loadData() {
    final token = context.read<AuthProvider>().authToken;
    if (token != null) context.read<TodoProvider>().loadTodos(authToken: token);
  }

  // ── Paginasi Implementasi ──
  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      final token = context.read<AuthProvider>().authToken;
      if (token != null) {
        context.read<TodoProvider>().loadMoreTodos(authToken: token);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TodoProvider>();
    final token = context.read<AuthProvider>().authToken ?? '';

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('My Tasks', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Color(0xFF880E4F))),
                  IconButton.filledTonal(
                    onPressed: () => context.push(RouteConstants.todosAdd).then((_) => _loadData()),
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
            ),
            
            // ── Filter Chips ──
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  _FilterChip(label: 'All', selected: provider.filter == TodoFilter.all, onTap: () => provider.setFilter(TodoFilter.all)),
                  const SizedBox(width: 10),
                  _FilterChip(label: 'Done', selected: provider.filter == TodoFilter.done, onTap: () => provider.setFilter(TodoFilter.done)),
                  const SizedBox(width: 10),
                  _FilterChip(label: 'Pending', selected: provider.filter == TodoFilter.pending, onTap: () => provider.setFilter(TodoFilter.pending)),
                ],
              ),
            ),
            const SizedBox(height: 10),

            Expanded(
              child: RefreshIndicator(
                onRefresh: () async => _loadData(),
                child: _buildList(provider, token),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(TodoProvider provider, String token) {
    if (provider.status == TodoStatus.loading && provider.todos.isEmpty) return const LoadingWidget();
    if (provider.status == TodoStatus.error) return AppErrorWidget(message: provider.errorMessage, onRetry: _loadData);
    if (provider.todos.isEmpty) return const Center(child: Text('No tasks found'));

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(20),
      itemCount: provider.todos.length + (provider.hasMore ? 1 : 0),
      itemBuilder: (ctx, i) {
        if (i == provider.todos.length) return const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()));
        
        final todo = provider.todos[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            onTap: () => context.push(RouteConstants.todosDetail(todo.id)).then((_) => _loadData()),
            leading: Checkbox(
              value: todo.isDone,
              activeColor: const Color(0xFFF06292),
              onChanged: (v) async {
                final ok = await provider.editTodo(authToken: token, todoId: todo.id, title: todo.title, description: todo.description, isDone: v ?? false);
                if (!ok && mounted) showAppSnackBar(context, message: provider.errorMessage, type: SnackBarType.error);
              },
            ),
            title: Text(todo.title, style: TextStyle(fontWeight: FontWeight.w700, decoration: todo.isDone ? TextDecoration.lineThrough : null)),
            subtitle: Text(todo.description, maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
          ),
        );
      },
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _FilterChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      checkmarkColor: Colors.white,
      selectedColor: const Color(0xFFF06292),
      labelStyle: TextStyle(color: selected ? Colors.white : Colors.black87, fontWeight: FontWeight.w600),
    );
  }
}
