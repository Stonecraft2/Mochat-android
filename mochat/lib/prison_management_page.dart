import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PrisonManagementPage extends StatefulWidget {
  final String nick;

  const PrisonManagementPage({
    super.key,
    required this.nick,
  });

  @override
  State<PrisonManagementPage> createState() =>
      _PrisonManagementPageState();
}

class _PrisonManagementPageState extends State<PrisonManagementPage> {
  final _db = Supabase.instance.client;

  static const Color _background = Color(0xFF101A28);
  static const Color _card = Color(0xFF1B293B);
  static const Color _blue = Color(0xFF319BC8);
  static const Color _red = Color(0xFFE53935);
  static const Color _green = Color(0xFF43A889);

  List<Map<String, dynamic>> _prisoners = [];
  List<Map<String, dynamic>> _history = [];
  Map<String, String> _names = {};

  bool _loading = true;
  bool _canRelease = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final user = _db.auth.currentUser;

      if (user == null) {
        throw Exception('Необходима авторизация');
      }

      // Проверяем право освобождения.
      try {
        final roleRow = await _db
            .from('user_roles')
            .select('role')
            .eq('user_id', user.id)
            .maybeSingle();

        final role = roleRow == null
            ? ''
            : (roleRow['role'] ?? '').toString().toLowerCase();

        _canRelease = role == 'owner' || role == 'admin';
      } catch (_) {
        _canRelease = false;
      }

      // Получаем записи о блокировках.
      final statusResult = await _db
          .from('user_moderation_status')
          .select(
            'user_id, ban_level, active_ban_until, '
            'ban_reason, is_permanent, updated_at',
          )
          .gt('ban_level', 0)
          .order('updated_at', ascending: false);

      final allStatuses =
          List<Map<String, dynamic>>.from(statusResult);

      final now = DateTime.now().toUtc();

      _prisoners = allStatuses.where((row) {
        if (row['is_permanent'] == true) {
          return true;
        }

        final until = row['active_ban_until'];

        if (until == null) return false;

        final date = DateTime.tryParse(until.toString());

        return date != null && date.isAfter(now);
      }).toList();

      // Получаем историю наказаний.
      final historyResult = await _db
          .from('moderation_history')
          .select(
            'id, target_user_id, moderator_id, action_type, '
            'ban_level, duration_minutes, reason, created_at, expires_at',
          )
          .order('created_at', ascending: false)
          .limit(100);

      _history = List<Map<String, dynamic>>.from(historyResult);

      // Собираем ID пользователей для получения ников.
      final ids = <String>{};

      for (final row in _prisoners) {
        ids.add(row['user_id'].toString());
      }

      for (final row in _history) {
        if (row['target_user_id'] != null) {
          ids.add(row['target_user_id'].toString());
        }

        if (row['moderator_id'] != null) {
          ids.add(row['moderator_id'].toString());
        }
      }

      _names = {};

      if (ids.isNotEmpty) {
        final profiles = await _db
            .from('profiles')
            .select('id, username')
            .inFilter('id', ids.toList());

        for (final profile in profiles) {
          final id = profile['id']?.toString();
          final name = profile['username']?.toString();

          if (id != null && name != null) {
            _names[id] = name;
          }
        }
      }

      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.toString();
        });
      }
    }
  }

  String _nickname(dynamic id) {
    if (id == null) return 'Неизвестный пользователь';

    return _names[id.toString()] ?? 'Пользователь';
  }

  String _remainingTime(dynamic value) {
    if (value == null) return 'Срок не указан';

    final until = DateTime.tryParse(value.toString());

    if (until == null) return 'Неизвестно';

    final difference = until.toUtc().difference(DateTime.now().toUtc());

    if (difference.isNegative) return 'Срок истёк';

    if (difference.inDays > 0) {
      return '${difference.inDays} дн. '
          '${difference.inHours % 24} ч.';
    }

    if (difference.inHours > 0) {
      return '${difference.inHours} ч. '
          '${difference.inMinutes % 60} мин.';
    }

    return '${difference.inMinutes + 1} мин.';
  }

  String _formatDate(dynamic value) {
    if (value == null) return 'Дата неизвестна';

    final date = DateTime.tryParse(value.toString())?.toLocal();

    if (date == null) return 'Дата неизвестна';

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$day.$month.${date.year} в $hour:$minute';
  }

  Future<void> _releaseUser(Map<String, dynamic> row) async {
    final id = row['user_id'].toString();
    final nickname = _nickname(id);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: _card,
          title: const Text(
            'Освободить пользователя?',
            style: TextStyle(color: Colors.white),
          ),
          content: Text(
            'Пользователь $nickname будет освобождён из Тюрьмы.',
            style: const TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: const Text('Отмена'),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, true),
              child: const Text(
                'Освободить',
                style: TextStyle(color: _green),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await _db.rpc(
        'release_from_prison',
        params: {
          'p_target_user_id': id,
        },
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$nickname освобождён из Тюрьмы'),
          backgroundColor: _green,
        ),
      );

      await _loadData();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Не удалось освободить: $e'),
          backgroundColor: _red,
        ),
      );
    }
  }

  Widget _emptyMessage(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.check_circle_outline,
              color: _green,
              size: 54,
            ),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPrisoners() {
    if (_prisoners.isEmpty) {
      return _emptyMessage('Сейчас в Тюрьме никого нет');
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(14),
      itemCount: _prisoners.length,
      itemBuilder: (context, index) {
        final row = _prisoners[index];

        final nickname = _nickname(row['user_id']);
        final permanent = row['is_permanent'] == true;
        final reason =
            (row['ban_reason'] ?? 'Причина не указана').toString();

        final level = row['ban_level'] ?? 0;

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: _red.withOpacity(0.35),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.lock,
                    color: _red,
                    size: 25,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      nickname,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    'Уровень $level',
                    style: const TextStyle(
                      color: _red,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Причина блокировки',
                style: TextStyle(
                  color: _blue,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                reason,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(
                    Icons.timer_outlined,
                    color: Colors.white54,
                    size: 17,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      permanent
                          ? 'Бессрочная блокировка'
                          : 'Осталось: ${_remainingTime(row['active_ban_until'])}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Обновлено: ${_formatDate(row['updated_at'])}',
                style: const TextStyle(
                  color: Colors.white38,
                  fontSize: 11,
                ),
              ),
              if (_canRelease) ...[
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _releaseUser(row),
                    icon: const Icon(Icons.lock_open),
                    label: const Text('Освободить'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildHistory() {
    if (_history.isEmpty) {
      return _emptyMessage('История наказаний пока пуста');
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(14),
      itemCount: _history.length,
      itemBuilder: (context, index) {
        final row = _history[index];

        final action =
            (row['action_type'] ?? '').toString().toLowerCase();

        final isRelease = action == 'release';
        final isWarning = action == 'warning';

        final color = isRelease
            ? _green
            : isWarning
                ? Colors.orange
                : _red;

        final title = isRelease
            ? 'Освобождение'
            : isWarning
                ? 'Предупреждение'
                : 'Блокировка';

        final target = _nickname(row['target_user_id']);
        final moderator = _nickname(row['moderator_id']);
        final reason =
            (row['reason'] ?? 'Причина не указана').toString();

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: _card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: color.withOpacity(0.3),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    isRelease
                        ? Icons.lock_open
                        : isWarning
                            ? Icons.warning_amber
                            : Icons.gavel,
                    color: color,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Пользователь: $target',
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 4),
              Text(
                'Кто выполнил: $moderator',
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 8),
              Text(
                'Причина: $reason',
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 8),
              Text(
                _formatDate(row['created_at']),
                style: const TextStyle(
                  color: Colors.white38,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: _background,
        appBar: AppBar(
          backgroundColor: _background,
          foregroundColor: Colors.white,
          title: const Text('Управление заключёнными'),
          actions: [
            IconButton(
              onPressed: _loading ? null : _loadData,
              icon: const Icon(Icons.refresh),
              tooltip: 'Обновить',
            ),
          ],
          bottom: const TabBar(
            indicatorColor: _blue,
            labelColor: _blue,
            unselectedLabelColor: Colors.white60,
            tabs: [
              Tab(
                icon: Icon(Icons.lock),
                text: 'В Тюрьме',
              ),
              Tab(
                icon: Icon(Icons.history),
                text: 'История',
              ),
            ],
          ),
        ),
        body: _loading
            ? const Center(
                child: CircularProgressIndicator(
                  color: _blue,
                ),
              )
            : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: _red,
                            size: 42,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Не удалось загрузить данные',
                            style: TextStyle(color: Colors.white),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _loadData,
                            child: const Text('Повторить'),
                          ),
                        ],
                      ),
                    ),
                  )
                : TabBarView(
                    children: [
                      RefreshIndicator(
                        color: _blue,
                        onRefresh: _loadData,
                        child: _buildPrisoners(),
                      ),
                      RefreshIndicator(
                        color: _blue,
                        onRefresh: _loadData,
                        child: _buildHistory(),
                      ),
                    ],
                  ),
      ),
    );
  }
}
