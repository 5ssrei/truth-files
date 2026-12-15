import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../theme/app_colors.dart';
import 'buttons.dart';
import 'sticky_note.dart';

/// 載入 API 資料：顯示載入中／錯誤（可重試）／內容。
class AsyncSection<T> extends StatefulWidget {
  const AsyncSection({super.key, required this.load, required this.builder});

  final Future<T> Function() load;
  final Widget Function(BuildContext context, T data) builder;

  @override
  State<AsyncSection<T>> createState() => _AsyncSectionState<T>();
}

class _AsyncSectionState<T> extends State<AsyncSection<T>> {
  late Future<T> _future = widget.load();

  void _retry() => setState(() {
        _future = widget.load();
      });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator(color: AppColors.gold)),
          );
        }
        if (snap.hasError) {
          final e = snap.error;
          final msg = e is ApiException ? e.message : '發生錯誤';
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                StickyNote.pink(text: msg),
                const SizedBox(height: 16),
                FileOutlineButton(label: '重試', icon: Icons.refresh, onPressed: _retry),
              ],
            ),
          );
        }
        return widget.builder(context, snap.data as T);
      },
    );
  }
}
