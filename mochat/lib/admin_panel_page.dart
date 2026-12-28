
import 'package:flutter/material.dart';
import 'prison_management_page.dart';

const adminBlue = Color(0xFF319BC8);
const adminBackground = Color(0xFF101A28);
const adminCard = Color(0xFF1B293B);

class AdminPanelPage extends StatelessWidget {
  final String nick;

  const AdminPanelPage({
    super.key,
    required this.nick,
  });

  @override
  Widget build(BuildContext context) {
    final sections = [
      _AdminSection(
        icon: Icons.dashboard_rounded,
        title: 'Обзор MoChat',
        subtitle: 'Общая информация и состояние мессенджера',
      ),
      _AdminSection(
        icon: Icons.people_alt_rounded,
        title: 'Пользователи',
        subtitle: 'Поиск, анкеты и управление аккаунтами',
      ),
      _AdminSection(
        icon: Icons.shield_rounded,
        title: 'Администрация',
        subtitle: 'Администраторы, модераторы и полномочия',
      ),
      _AdminSection(
        icon: Icons.block_rounded,
        title: 'Блокировки',
        subtitle: 'Наказания и история ограничений',
      ),
      _AdminSection(
        icon: Icons.forum_rounded,
        title: 'Управление комнатами',
        subtitle: 'Создание, редактирование и доступ',
      ),
      _AdminSection(
        icon: Icons.flag_rounded,
        title: 'Жалобы',
        subtitle: 'Обращения и сообщения о нарушениях',
      ),
      _AdminSection(
        icon: Icons.history_rounded,
        title: 'Журнал действий',
        subtitle: 'История действий администрации',
      ),
      _AdminSection(
        icon: Icons.campaign_rounded,
        title: 'Объявления',
        subtitle: 'Новости и уведомления для пользователей',
      ),
      _AdminSection(
        icon: Icons.analytics_rounded,
        title: 'Статистика',
        subtitle: 'Активность и развитие MoChat',
      ),
      _AdminSection(
        icon: Icons.settings_rounded,
        title: 'Настройки и безопасность',
        subtitle: 'Защита и системные параметры',
      ),
    ];

    return Scaffold(
      backgroundColor: adminBackground,
      appBar: AppBar(
        backgroundColor: adminBackground,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Панель администратора',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF183D5B),
                    Color(0xFF17283D),
                  ],
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: adminBlue.withValues(alpha: 0.6),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.shield_moon_rounded,
                        color: Color(0xFF69C7FF),
                        size: 30,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'MoChat Control Center',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Центр управления мессенджером',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Icon(
                        Icons.verified_user,
                        color: Color(0xFF69C7FF),
                        size: 19,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        'Главный администратор: $nick',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'УПРАВЛЕНИЕ MOCHAT',
              style: TextStyle(
                color: Colors.white60,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 12),
            ...sections.map(
              (section) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Material(
                  color: adminCard,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
  if (section.title == 'Блокировки') {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PrisonManagementPage(nick: nick),
      ),
    );
  } else {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Раздел «${section.title}» будет подключён позже',
        ),
      ),
    );
  }
},
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 16,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: adminBlue.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              section.icon,
                              color: const Color(0xFF69C7FF),
                              size: 23,
                            ),
                          ),
                          const SizedBox(width: 13),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  section.title,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  section.subtitle,
                                  style: const TextStyle(
                                    color: Colors.white60,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right,
                            color: Colors.white54,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminSection {
  final IconData icon;
  final String title;
  final String subtitle;

  const _AdminSection({
    required this.icon,
    required this.title,
    required this.subtitle,
  });
}

