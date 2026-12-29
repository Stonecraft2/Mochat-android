
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'supabase_config.dart';
import 'auth_service.dart';
import 'admin_panel_page.dart';
import 'dart:async';

const secureStorage = FlutterSecureStorage();
final GlobalKey<NavigatorState> moChatNavigatorKey =
    GlobalKey<NavigatorState>();
RealtimeChannel? privateNotificationChannel;
OverlayEntry? privateMessageOverlay;
Timer? privateMessageOverlayTimer;
String? activePrivateChatUserId;

void startPrivateNotificationListener() {
  final supabase = Supabase.instance.client;
  final userId = supabase.auth.currentUser?.id ?? '';

  if (userId.isEmpty) return;

  if (privateNotificationChannel != null) {
    unawaited(supabase.removeChannel(privateNotificationChannel!));
  }

  privateNotificationChannel = supabase
      .channel('private_notifications_$userId')
      .onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'private_messages',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'receiver_id',
          value: userId,
        ),
        callback: (payload) {
          final senderId =
              payload.newRecord['sender_id']?.toString() ?? '';

          if (senderId.isEmpty) return;

          if (activePrivateChatUserId == senderId) return;

          unawaited(showPrivateMessageNotification());
        },
      )
      .subscribe();
}

void hidePrivateMessageNotification() {
  privateMessageOverlayTimer?.cancel();
  privateMessageOverlayTimer = null;

  final overlay = privateMessageOverlay;
  privateMessageOverlay = null;

  overlay?.remove();
}

Future<void> showPrivateMessageNotification() async {
  final navigator = moChatNavigatorKey.currentState;
  final overlayState = moChatNavigatorKey.currentState?.overlay;

  if (navigator == null || overlayState == null) return;

      final supabase = Supabase.instance.client;
  final userId = supabase.auth.currentUser?.id ?? '';

  if (userId.isEmpty) return;

  var unreadCount = 0;

  try {
    final unreadRows = await supabase
        .from('private_messages')
        .select('id')
        .eq('receiver_id', userId)
        .isFilter('read_at', null);

    unreadCount = unreadRows.length;
  } catch (e) {
    unreadCount = 1;
  }

  hidePrivateMessageNotification();

  bool isVisible = true;
  StateSetter? updateOverlay;

  privateMessageOverlay = OverlayEntry(
    builder: (context) {
      return Positioned(
        top: 0,
        left: 16,
        right: 16,
        child: SafeArea(
          bottom: false,
          child: StatefulBuilder(
            builder: (context, setOverlayState) {
              updateOverlay = setOverlayState;

              return AnimatedOpacity(
                opacity: isVisible ? 1 : 0,
                duration: const Duration(milliseconds: 300),
                child: Material(
                  color: Colors.transparent,
                  child: GestureDetector(
                    onTap: () {
                      hidePrivateMessageNotification();

                      navigator.push(
                        MaterialPageRoute(
                          builder: (_) =>
                              const PrivateMessagesListPage(),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10243D),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: const Color(0xFFD8B45A),
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.25),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.mark_email_unread_rounded,
                            color: Color(0xFFD8B45A),
                            size: 30,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Приватное сообщение',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 9),
          if (unreadCount > 0)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 7,
                vertical: 3,
              ),
              decoration: const BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
              ),
              child: Text(
                unreadCount > 99 ? '99+' : unreadCount.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 4),
      const Text(
        'У вас новое сообщение',
        style: TextStyle(
          color: Color(0xFFD5DCE5),
          fontSize: 13,
        ),
      ),
    ],
  ),
),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: Color(0xFFD8B45A),
                            size: 27,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
    },
  );

  overlayState.insert(privateMessageOverlay!);

  privateMessageOverlayTimer = Timer(
    const Duration(milliseconds: 4700),
    () {
      updateOverlay?.call(() {
        isVisible = false;
      });

      privateMessageOverlayTimer = Timer(
        const Duration(milliseconds: 350),
        hidePrivateMessageNotification,
      );
    },
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
    await initializeSupabase();
      runApp(const MoChatApp());
      }

      const Color moBlue = Color(0xFF78C9E8);
      const Color moBlueDark = Color(0xFF319BC8);
      const Color moBrown = Color(0xFFD8C3A5);
      const Color moBackground = Color(0xFFF1F2F3);
      const Color moGreen = Color(0xFF36A852);
      const Color moRed = Color(0xFFF5094B);
      
class MoChatApp extends StatelessWidget {
  const MoChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
  navigatorKey: moChatNavigatorKey,
  title: 'MoChat',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: false,
        fontFamily: 'Roboto',
        scaffoldBackgroundColor: moBackground,
        colorScheme: ColorScheme.fromSeed(seedColor: moBlueDark),
      ),
      home: const LoginPage(),
    );
  }
}

class SnowBackground extends StatelessWidget {
  final Widget child;
  const SnowBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFEAF8FD), Color(0xFFD8F0FA)],
            ),
          ),
        ),
        CustomPaint(painter: SnowPainter()),
        child,
      ],
    );
  }
}

class SnowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.62)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    final points = <Offset>[
      const Offset(24, 55), const Offset(105, 130),
      const Offset(245, 65), const Offset(330, 180),
      const Offset(65, 290), const Offset(190, 370),
      const Offset(300, 440), const Offset(30, 520),
      const Offset(235, 610), const Offset(350, 700),
    ];
    for (final point in points) {
      final x = point.dx % (size.width == 0 ? 1 : size.width);
      final y = point.dy % (size.height == 0 ? 1 : size.height);
      canvas.drawLine(Offset(x - 5, y), Offset(x + 5, y), paint);
      canvas.drawLine(Offset(x, y - 5), Offset(x, y + 5), paint);
      canvas.drawLine(Offset(x - 3.5, y - 3.5), Offset(x + 3.5, y + 3.5), paint);
      canvas.drawLine(Offset(x - 3.5, y + 3.5), Offset(x + 3.5, y - 3.5), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class BlueHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onBack;
  const BlueHeader({super.key, required this.title, this.onBack});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 54,
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [Color(0xFF9BDAF0), moBlueDark]),
      ),
      child: Row(
        children: [
          if (onBack != null)
            IconButton(
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back, color: Colors.white),
            )
          else
            const SizedBox(width: 14),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
                shadows: [Shadow(color: Colors.black26, blurRadius: 2)],
              ),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}


class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final nickController = TextEditingController();
  final passwordController = TextEditingController();

  bool remember = true;
  bool loading = false;
  bool passwordVisible = false;

  @override
  void initState() {
    super.initState();
    loadSavedCredentials();
  }

  Future<void> loadSavedCredentials() async {
    final savedNick = await secureStorage.read(key: 'saved_nick');
    final savedPassword = await secureStorage.read(key: 'saved_password');

    if (!mounted) return;

    if (savedNick != null && savedPassword != null) {
      setState(() {
        nickController.text = savedNick;
        passwordController.text = savedPassword;
        remember = true;
      });
    }
  }

  @override
  void dispose() {
    nickController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  void openRooms(String nick, String? role) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => RoomsPage(nick: nick, role: role),
      ),
    );
  }

  Future<void> enter() async {
    if (loading) return;

    final nick = nickController.text.trim();
    final password = passwordController.text;

    if (nick.isEmpty || password.isEmpty) {
      showMessage(context, 'Введите никнейм и пароль');
      return;
    }

    setState(() => loading = true);

    try {
      await AuthService.login(nick, password);
        startPrivateNotificationListener();
      await applyPendingNicknameColor();

      if (remember) {
        await secureStorage.write(key: 'saved_nick', value: nick);
        await secureStorage.write(key: 'saved_password', value: password);
      } else {
        await secureStorage.delete(key: 'saved_nick');
        await secureStorage.delete(key: 'saved_password');
      }

      final role = await AuthService.getUserRole();

      if (!mounted) return;

      final savedRoomId =
          await secureStorage.read(key: 'last_room_id_$nick');

      if (savedRoomId != null) {
        final savedRoom = await Supabase.instance.client
            .from('rooms')
            .select('id, name')
            .eq('id', savedRoomId)
            .maybeSingle();

        if (!mounted) return;

        if (savedRoom != null) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => ChatPage(
                nick: nick,
                room: savedRoom['name'].toString(),
                roomId: savedRoom['id'].toString(),
              ),
            ),
          );
          return;
        }
      }

      openRooms(nick, role);
    } catch (e) {
      if (!mounted) return;
      showMessage(
        context,
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> register() async {
    if (loading) return;

    final nick = nickController.text.trim();
    final password = passwordController.text;

    if (nick.isEmpty || password.isEmpty) {
      showMessage(context, 'Введите никнейм и пароль');
      return;
    }

    setState(() => loading = true);

    try {
      await AuthService.register(nick, password);
      await AuthService.login(nick, password);
        startPrivateNotificationListener();
      await applyPendingNicknameColor();

      final role = await AuthService.getUserRole();

      if (!mounted) return;

      showMessage(context, 'Регистрация успешна!');
      openRooms(nick, role);
    } catch (e) {
      if (!mounted) return;
      showMessage(
        context,
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Widget winterField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool password = false,
  }) {
    return Container(
      height: 72,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0.92),
            const Color(0xFFBDEAFF).withValues(alpha: 0.82),
          ],
        ),
        borderRadius: BorderRadius.circular(34),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00AFFF).withValues(alpha: 0.45),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        enabled: !loading,
        obscureText: password && !passwordVisible,
        style: const TextStyle(
          color: Color(0xFF063D91),
          fontSize: 20,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 22),
          prefixIcon: Icon(
            icon,
            color: const Color(0xFF06449E),
            size: 31,
          ),
          hintText: label,
          hintStyle: const TextStyle(
            color: Color(0xFF06449E),
            fontSize: 20,
          ),
          suffixIcon: password
              ? IconButton(
                  onPressed: () {
                    setState(() => passwordVisible = !passwordVisible);
                  },
                  icon: Icon(
                    passwordVisible
                        ? Icons.visibility
                        : Icons.visibility_off,
                    color: const Color(0xFF06449E),
                    size: 28,
                  ),
                )
              : null,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF063D91),
      body: FallingMoChatBackground(
  child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: 22,
              vertical: 12,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  children: [
                    const SizedBox(height: 20),

                    const Text(
                      'MoChat',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'serif',
                        fontStyle: FontStyle.italic,
                        fontSize: 65,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: 1,
                        shadows: [
                          Shadow(
                            color: Color(0xFF002B70),
                            blurRadius: 8,
                            offset: Offset(2, 5),
                          ),
                          Shadow(
                            color: Color(0xFF79DFFF),
                            blurRadius: 24,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      'Общайся • Дружи • Найди себя!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.w600,
                        shadows: [
                          Shadow(
                            color: Color(0xFF003B83),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    Container(
                      height: 3,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Colors.transparent,
                            Color(0xFF8DF2FF),
                            Colors.white,
                            Color(0xFF8DF2FF),
                            Colors.transparent,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.cyanAccent.withValues(alpha: 0.8),
                            blurRadius: 12,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Colors.white.withValues(alpha: 0.78),
                            const Color(0xFF8DD9FF).withValues(alpha: 0.72),
                            Colors.white.withValues(alpha: 0.62),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(36),
                        border: Border.all(
                          color: Colors.white,
                          width: 2.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF00BFFF)
                                .withValues(alpha: 0.55),
                            blurRadius: 28,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          winterField(
                            controller: nickController,
                            label: 'Ваш никнейм',
                            icon: Icons.person,
                          ),

                          const SizedBox(height: 20),

                          winterField(
                            controller: passwordController,
                            label: 'Пароль',
                            icon: Icons.lock,
                            password: true,
                          ),

                          const SizedBox(height: 16),

                          Row(
                            children: [
                              Checkbox(
                                value: remember,
                                activeColor: const Color(0xFF087FE8),
                                checkColor: Colors.white,
                                side: const BorderSide(
                                  color: Color(0xFF078FEA),
                                  width: 2.5,
                                ),
                                onChanged: loading
                                    ? null
                                    : (value) {
                                        setState(() {
                                          remember = value ?? false;
                                        });
                                      },
                              ),
                              const Expanded(
                                child: Text(
                                  'Запомнить меня',
                                  style: TextStyle(
                                    color: Color(0xFF063D91),
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 12),

                          _WinterLoginButton(
                            title: loading ? 'Входим...' : 'Войти',
                            primary: true,
                            onTap: loading ? null : enter,
                          ),

                          const SizedBox(height: 20),

                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  height: 2,
                                  color: const Color(0xFF087EDB),
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 14),
                                child: Text(
                                  'ИЛИ',
                                  style: TextStyle(
                                    color: Color(0xFF06449E),
                                    fontSize: 19,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Container(
                                  height: 2,
                                  color: const Color(0xFF087EDB),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 18),

                          _WinterLoginButton(
                            title: 'Зарегистрироваться',
                            primary: false,
                            onTap: loading ? null : register,
                          ),

                          if (loading)
                            const Padding(
                              padding: EdgeInsets.only(top: 18),
                              child: CircularProgressIndicator(
                                color: Color(0xFF087FE8),
                              ),
                            ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 28),

                    SizedBox(
                      width: 250,
                      child: _WinterLoginButton(
                        title: 'Настройки',
                        primary: false,
                        icon: Icons.settings,
                        onTap: () => showSettings(context),
                      ),
                    ),

                    const SizedBox(height: 130),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WinterLoginButton extends StatelessWidget {
  final String title;
  final bool primary;
  final IconData? icon;
  final VoidCallback? onTap;

  const _WinterLoginButton({
    required this.title,
    required this.primary,
    this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 72,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: primary
              ? const [
                  Color(0xFF0879E9),
                  Color(0xFF0054C8),
                  Color(0xFF078FEF),
                ]
              : [
                  Colors.white.withValues(alpha: 0.95),
                  const Color(0xFFBCEAFF).withValues(alpha: 0.95),
                ],
        ),
        borderRadius: BorderRadius.circular(34),
        border: Border.all(
          color: primary ? const Color(0xFFB9F7FF) : Colors.white,
          width: 2.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00BFFF)
                .withValues(alpha: primary ? 0.65 : 0.4),
            blurRadius: primary ? 20 : 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(34),
          onTap: onTap,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  color: const Color(0xFF06449E),
                  size: 30,
                ),
                const SizedBox(width: 12),
              ],
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: primary ? Colors.white : const Color(0xFF063D91),
                  fontSize: primary ? 30 : 22,
                  fontWeight: FontWeight.w800,
                  shadows: primary
                      ? const [
                          Shadow(
                            color: Color(0xFF003B83),
                            blurRadius: 8,
                          ),
                        ]
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


class WinterLoginPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    final background = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF002B70),
          Color(0xFF0059B5),
          Color(0xFF168FD8),
          Color(0xFF9BDFFF),
        ],
      ).createShader(rect);

    canvas.drawRect(rect, background);

    final glow = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: 0.22),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.5, size.height * 0.58),
          radius: size.width * 0.8,
        ),
      );

    canvas.drawRect(rect, glow);

    final stars = [
      Offset(0.08, 0.05),
      Offset(0.19, 0.12),
      Offset(0.35, 0.04),
      Offset(0.52, 0.10),
      Offset(0.72, 0.06),
      Offset(0.91, 0.14),
      Offset(0.14, 0.25),
      Offset(0.82, 0.29),
      Offset(0.04, 0.42),
      Offset(0.95, 0.48),
      Offset(0.22, 0.60),
      Offset(0.77, 0.67),
      Offset(0.10, 0.78),
      Offset(0.88, 0.83),
    ];

    for (final star in stars) {
      final center = Offset(
        star.dx * size.width,
        star.dy * size.height,
      );

      canvas.drawCircle(
        center,
        2.2,
        Paint()..color = Colors.white.withValues(alpha: 0.9),
      );

      canvas.drawCircle(
        center,
        7,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.22)
          ..maskFilter = const MaskFilter.blur(
            BlurStyle.normal,
            5,
          ),
      );

      canvas.drawLine(
        Offset(center.dx - 5, center.dy),
        Offset(center.dx + 5, center.dy),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.8)
          ..strokeWidth = 1,
      );

      canvas.drawLine(
        Offset(center.dx, center.dy - 5),
        Offset(center.dx, center.dy + 5),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.8)
          ..strokeWidth = 1,
      );
    }

    final snowPositions = [
      Offset(0.06, 0.12),
      Offset(0.28, 0.06),
      Offset(0.48, 0.025),
      Offset(0.68, 0.13),
      Offset(0.92, 0.19),
      Offset(0.03, 0.36),
      Offset(0.96, 0.40),
      Offset(0.12, 0.65),
      Offset(0.88, 0.72),
    ];

    for (final point in snowPositions) {
      final center = Offset(
        point.dx * size.width,
        point.dy * size.height,
      );

      canvas.drawCircle(
        center,
        3,
        Paint()..color = Colors.white.withValues(alpha: 0.65),
      );

      canvas.drawCircle(
        center,
        8,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.18)
          ..maskFilter = const MaskFilter.blur(
            BlurStyle.normal,
            5,
          ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant WinterLoginPainter oldDelegate) {
    return false;
  }
}


class FallingMoChatBackground extends StatefulWidget {
  final Widget child;

  const FallingMoChatBackground({
    super.key,
    required this.child,
  });

  @override
  State<FallingMoChatBackground> createState() =>
      _FallingMoChatBackgroundState();
}

class _FallingMoChatBackgroundState
    extends State<FallingMoChatBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller;

  @override
  void initState() {
    super.initState();

    controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 22),
    )..repeat();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        return CustomPaint(
          painter: FallingMoChatPainter(
            progress: controller.value,
          ),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

class FallingMoChatPainter extends CustomPainter {
  final double progress;

  FallingMoChatPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    final background = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF102D46),
          Color(0xFF153B59),
          Color(0xFF081D32),
        ],
      ).createShader(rect);

    canvas.drawRect(rect, background);

    final glow = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF319BC8).withValues(alpha: 0.22),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.5, size.height * 0.45),
          radius: size.width * 0.8,
        ),
      );

    canvas.drawRect(rect, glow);

    const positions = [
      0.04, 0.15, 0.27, 0.39, 0.51,
      0.63, 0.75, 0.87, 0.96, 0.10,
      0.32, 0.55, 0.78, 0.91, 0.21,
      0.45, 0.69, 0.83,
    ];

    const phases = [
      0.1, 0.6, 0.3, 0.8, 0.2,
      0.9, 0.4, 0.7, 0.5, 0.95,
      0.15, 0.65, 0.35, 0.85, 0.45,
      0.75, 0.25, 0.55,
    ];

    for (int i = 0; i < positions.length; i++) {
      final y = ((phases[i] + progress * (0.55 + (i % 4) * 0.12)) %
              1.2) -
          0.1;

      final textPainter = TextPainter(
        text: TextSpan(
          text: 'MoChat',
          style: TextStyle(
            color: const Color(0xFF75D9FF).withValues(
              alpha: 0.13 + (i % 3) * 0.04,
            ),
            fontSize: 9 + (i % 3) * 2.0,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.2,
          ),
        ),
        textDirection: TextDirection.ltr,
      );

      textPainter.layout();

      final x = positions[i] * size.width;
final centerY = y * size.height;

canvas.save();

canvas.translate(
  x + textPainter.width / 2,
  centerY + textPainter.height / 2,
);

canvas.rotate(
  progress * 6.28318 * (i.isEven ? 1 : -1) + i * 0.35,
);

textPainter.paint(
  canvas,
  Offset(
    -textPainter.width / 2,
    -textPainter.height / 2,
  ),
);

canvas.restore();
   }
  }

  @override
  bool shouldRepaint(covariant FallingMoChatPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
    
class RoomInfo {
  final String id;
    final String name;
      final int online;

        const RoomInfo({
            required this.id,
                required this.name,
                    this.online = 0,
                      });

                        factory RoomInfo.fromMap(Map<String, dynamic> map) {
                            return RoomInfo(
                                  id: map['id'].toString(),
                                        name: map['name'].toString(),
                                            );
                                              }
                                              }

                                              class RoomsPage extends StatefulWidget {
                                                  final String nick;
                                                    final String? role;

                                                      const RoomsPage({
                                                          super.key,
                                                              required this.nick,
                                                                  this.role,
                                                                    });

                                                    @override
                                                      State<RoomsPage> createState() => _RoomsPageState();
                                                      }

                                                      class _RoomsPageState extends State<RoomsPage> {
                                                        final supabase = Supabase.instance.client;
                                                            final Map<String, RealtimeChannel> roomPresenceChannels = {};
                                                             final Map<String, int> onlineCounts = {};

                                                          late Future<List<RoomInfo>> roomsFuture;

                                                            @override
                                                              void initState() {
                                                                  super.initState();
                                                                      roomsFuture = loadRooms();
                                                                        }

                                                                          Future<List<RoomInfo>> loadRooms() async {
                                                                              final data = await supabase
                                                                                      .from('rooms')
                                                                                              .select('id, name')
                                                                                                      .order('created_at');

                                                                                                          final rooms = (data as List)
    .map((room) => RoomInfo.fromMap(room))
    .toList();

startRoomsPresence(rooms);

return rooms;
}                                                                                                                                                      void startRoomsPresence(List<RoomInfo> rooms) {
  final user = supabase.auth.currentUser;
  if (user == null) return;

  for (final room in rooms) {
    final channel = supabase.channel(
      'room_presence_${room.id}',
    );

    roomPresenceChannels[room.id] = channel;

    void refreshCount() {
  if (!mounted) return;

  final onlineUserIds = <String>{};

for (final entry in channel.presenceState()) {
  for (final presence in entry.presences) {
    final userId = presence.payload['user_id']?.toString();

    if (userId != null && userId.isNotEmpty) {
      onlineUserIds.add(userId);
    }
  }
}

final count = onlineUserIds.length;

  setState(() {
    onlineCounts[room.id] = count;
  });
}

channel
    .onPresenceSync((payload) {
      refreshCount();
    })
    .onPresenceJoin((payload) {
      refreshCount();
    })
    .onPresenceLeave((payload) {
      refreshCount();
    })
    .subscribe();
  }
 }
                                                                                                                            @override
void dispose() {
  for (final channel in roomPresenceChannels.values) {
    unawaited(supabase.removeChannel(channel));
  }

  roomPresenceChannels.clear();

  super.dispose();
}

                                                                                                                              @override
                                                                                                                                Widget build(BuildContext context) {
                                                                                                                                    return Scaffold(
                                                                                                                                          body: SnowBackground(
                                                                                                                                                  child: SafeArea(
                                                                                                                                                            child: Column(
                                                                                                                                                                        children: [
                                                                                                                                                                                      const BlueHeader(title: 'MoChat'),
if (widget.role == 'owner')
  Container(
    width: double.infinity,
    margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
    padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 12),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: moBlueDark, width: 1),
    ),
    child: const Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.verified_user, color: moBlueDark, size: 18),
        SizedBox(width: 7),
        Text(
          'ГЛАВНЫЙ АДМИНИСТРАТОР',
          style: TextStyle(
            color: moBlueDark,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
      ],
    ),
  ),
if (widget.role == 'owner')
  Padding(
    padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
    child: SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AdminPanelPage(
                nick: widget.nick,
              ),
            ),
          );
        },
        icon: const Icon(Icons.admin_panel_settings),
        label: const Text('ПАНЕЛЬ АДМИНИСТРАТОРА'),
        style: ElevatedButton.styleFrom(
          backgroundColor: moBlueDark,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
          ),
        ),
      ),
    ),
  ),
                                                                                                                                                                            
                                                                                                                                                                                                    Expanded(
                                                                                                                                                                                                                    child: FutureBuilder<List<RoomInfo>>(
                                                                                                                                                                                                                                      future: roomsFuture,
                                                                                                                                                                                                                                                        builder: (context, snapshot) {
                                                                                                                                                                                                                                                                            if (snapshot.connectionState ==
                                                                                                                                                                                                                                                                                                    ConnectionState.waiting) {
                                                                                                                                                                                                                                                                                                                          return const Center(
                                                                                                                                                                                                                                                                                                                                                  child: CircularProgressIndicator(),
                                                                                                                                                                                                                                                                                                                                                                        );
                                                                                                                                                                                                                                                                                                                                                                                            }

                                                                                                                                                                                                                                                                                                                                                                                                                if (snapshot.hasError) {
                                                                                                                                                                                                                                                                                                                                                                                                                                      return Center(
                                                                                                                                                                                                                                                                                                                                                                                                                                                              child: Text(
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        'Ошибка загрузки комнат: ${snapshot.error}',
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  textAlign: TextAlign.center,
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          ),
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                );
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    }

                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        final rooms = snapshot.data ?? [];

                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            if (rooms.isEmpty) {
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  return const Center(
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          child: Text('Комнат пока нет'),
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                );
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    }

                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        return ListView.separated(
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              padding: const EdgeInsets.fromLTRB(12, 18, 12, 12),
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    itemCount: rooms.length,
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          separatorBuilder: (_, __) =>
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    const SizedBox(height: 7),
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          itemBuilder: (context, index) {
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  final room = rooms[index];

                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          return Material(
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    color: Colors.white.withValues(alpha: 0.94),
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              borderRadius: BorderRadius.circular(5),
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        child: InkWell(
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    borderRadius: BorderRadius.circular(5),
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                onTap: () async {
   final userId = supabase.auth.currentUser?.id;

  if (userId == null) return;

  final membership = await supabase
      .from('room_members')
      .select('room_id')
      .eq('room_id', room.id)
      .eq('user_id', userId)
      .maybeSingle();

  if (membership == null) {
    await supabase.from('room_members').insert({
      'room_id': room.id,
      'user_id': userId,
      'role': widget.role ?? 'member',
    });
  }                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    
  await secureStorage.write(
    key: 'last_room_id_${widget.nick}',
    value: room.id,
  );

  await secureStorage.write(
    key: 'last_room_name_${widget.nick}',
    value: room.name,
  );

  if (!mounted) return;

  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ChatPage(
        nick: widget.nick,
        room: room.name,
        roomId: room.id,
      ),
    ),
  );
},
child: Padding(
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    padding: const EdgeInsets.symmetric(
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    horizontal: 12,
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    vertical: 13,
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  ),
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                child: Row(
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                children: [
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  const Icon(
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      Icons.arrow_circle_right,
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          color: moGreen,
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              size: 27,
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                ),
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  const SizedBox(width: 12),
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    Expanded(
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        child: Text(
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              room.name,
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    style: const TextStyle(
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            color: moBlueDark,
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    fontSize: 18,
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            fontWeight: FontWeight.w600,
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  ),
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      ),
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        ),
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          Container(
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              padding: const EdgeInsets.symmetric(
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    horizontal: 9,
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          vertical: 4,
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              ),
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  decoration: BoxDecoration(
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        color: moRed,
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              borderRadius: BorderRadius.circular(15),
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  ),
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      child: Text(
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            '${onlineCounts[room.id] ?? 0}',
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  style: const TextStyle(
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          color: Colors.white,
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  fontSize: 13,
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        ),
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            ),
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              ),
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                const SizedBox(width: 8),
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  const Icon(
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      Icons.chevron_right,
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          color: Colors.grey,
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            ),
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            ],
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          ),
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      ),
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                ),
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        );
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              },
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  );
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    },
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    ),
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  ),
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                Container(
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                height: 34,
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                color: moBlueDark,
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                alignment: Alignment.center,
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                child: Text(
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  'MoChat  •  ${TimeOfDay.now().format(context)}',
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    style: const TextStyle(color: Colors.white),
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    ),
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  ),
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              ],
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        ),
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                ),
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      ),
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          );
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            }
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            }
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            


class ChatMessage {
  final String nick;
  final String message;
  final Color color;
  final bool isSystem;
  final DateTime? createdAt;
  final String? senderId;
  final String? replyToUserId;

  const ChatMessage(
    this.nick,
    this.message,
    this.color, {
    this.isSystem = false,
    this.createdAt,
    this.senderId,
    this.replyToUserId,
  });
}


class ChatPage extends StatefulWidget {
  final String nick;
  final String room;
  final String roomId;
  final String? initialMessage;

  const ChatPage({
    super.key,
    required this.nick,
    required this.room,
    required this.roomId,
    this.initialMessage,
  });

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final supabase = Supabase.instance.client;

  RealtimeChannel? messagesChannel;
RealtimeChannel? presenceChannel;
RealtimeChannel? roomAlertsChannel;
Timer? banCheckTimer;
bool banRedirecting = false;
bool presenceInitialized = false;
bool presenceHasSynced = false;

  final controller = TextEditingController();
    String? replyToUserId;
  final scrollController = ScrollController();

  final messages = <ChatMessage>[];
  final roomEvents = <ChatMessage>[];

  List<ChatMessage> get allChatItems {
    final items = [...messages, ...roomEvents];
    items.sort((a, b) {
      final dateA = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final dateB = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return dateA.compareTo(dateB);
    });
    return items;
  }

      final ValueNotifier<List<Map<String, dynamic>>> roomUsersNotifier =
      ValueNotifier([]);
  final Map<String, Map<String, dynamic>> knownRoomUsers = {};
  
  
  bool isLoading = true;
  String currentRole = 'member';
  bool roleLoaded = false;

bool get canModerate =>
    ['owner', 'admin', 'moderator'].contains(currentRole);
  bool showWelcome = true;

  @override
  void initState() {
    super.initState();
      loadCurrentRole();
    if (widget.initialMessage != null) {
  controller.text = widget.initialMessage!;
    }

    Future.delayed(const Duration(seconds: 30), () {
      if (!mounted) return;
      setState(() {
        showWelcome = false;
      });
    });

      loadMessages();
subscribeToMessages();
subscribeToRoomAlerts();
startRoomPresence();
startBanStatusWatcher();
  }
    void startBanStatusWatcher() {
  if (widget.room.trim().toLowerCase() == 'тюрьма') return;

  banCheckTimer?.cancel();

  unawaited(checkBanAndMoveToPrison());

  banCheckTimer = Timer.periodic(
    const Duration(seconds: 5),
    (_) {
      unawaited(checkBanAndMoveToPrison());
    },
  );
}

Future<void> checkBanAndMoveToPrison() async {
  if (!mounted || banRedirecting) return;

  if (widget.room.trim().toLowerCase() == 'тюрьма') return;

  try {
    final user = supabase.auth.currentUser;
    if (user == null) return;

    final status = await supabase
        .from('user_moderation_status')
        .select('ban_level, active_ban_until, is_permanent')
        .eq('user_id', user.id)
        .maybeSingle();

    if (status == null) return;

    final banLevel = (status['ban_level'] as num?)?.toInt() ?? 0;
    final isPermanent = status['is_permanent'] == true;

    final until = DateTime.tryParse(
      status['active_ban_until']?.toString() ?? '',
    );

    final isActiveBan = isPermanent ||
        (banLevel > 0 &&
            until != null &&
            until.isAfter(DateTime.now().toUtc()));

    if (!isActiveBan) return;

    final prisonRoom = await supabase
        .from('rooms')
        .select('id, name')
        .eq('name', 'Тюрьма')
        .maybeSingle();

    if (prisonRoom == null || !mounted) return;

    final prisonId = prisonRoom['id'].toString();
    final prisonName = prisonRoom['name'].toString();

    banRedirecting = true;
    banCheckTimer?.cancel();

    await leaveRoomExplicitly();

    await secureStorage.write(
      key: 'last_room_id_${widget.nick}',
      value: prisonId,
    );

    await secureStorage.write(
      key: 'last_room_name_${widget.nick}',
      value: prisonName,
    );

    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => ChatPage(
          nick: widget.nick,
          room: prisonName,
          roomId: prisonId,
        ),
      ),
    );
  } catch (e) {
    debugPrint('BAN STATUS CHECK ERROR: $e');
  }
}
  Future<void> loadCurrentRole() async {
  final role = await AuthService.getUserRole();

  if (!mounted) return;

  setState(() {
  currentRole = (role ?? 'member').toLowerCase();
  roleLoaded = true;
});
}

Future<void> sendWarning(
  String targetUserId,
  String reason,
) async {
  try {
    await supabase.rpc(
      'issue_warning',
      params: {
        'p_target_user_id': targetUserId,
        'p_room_id': widget.roomId,
        'p_reason': reason,
      },
    );
  

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Предупреждение отправлено'),
      ),
    );
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          e.toString().replaceFirst('Exception: ', ''),
        ),
      ),
    );
  }
}
    
Future<void> sendBan(
  String targetUserId,
  int? durationMinutes,
  String reason,
) async {
  try {
    await supabase.rpc(
      'issue_ban',
      params: {
        'p_target_user_id': targetUserId,
        'p_room_id': widget.roomId,
        'p_duration_minutes': durationMinutes,
        'p_reason': reason,
      },
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Пользователь отправлен в Тюрьму'),
      ),
    );
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          e.toString().replaceFirst('Exception: ', ''),
        ),
      ),
    );
  }
}
  Future<void> loadMessages() async {
    try {
      final data = await supabase
          .from('messages')
          .select('sender_id, content, created_at, reply_to_user_id, is_system')
          .eq('room_id', widget.roomId)
          .order('created_at', ascending: true);

      final senderIds = data
          .map((row) => row['sender_id'] as String)
          .toSet()
          .toList();

      final names = <String, String>{};
      final colors = <String, Color>{};

      if (senderIds.isNotEmpty) {
        final profiles = await supabase
            .from('profiles')
            .select('id, username, nickname_color')
            .inFilter('id', senderIds);

        for (final profile in profiles) {
          final id = profile['id'] as String;
          names[id] = profile['username'] as String? ?? 'Пользователь';

          final rawColor = profile['nickname_color'] as String?;
          if (rawColor != null && rawColor.isNotEmpty) {
            final colorValue = int.tryParse(rawColor, radix: 16);
            if (colorValue != null) {
              colors[id] = Color(colorValue);
            }
          }
        }
      }

      final loadedMessages = <ChatMessage>[];

for (final row in data) {
  final senderId = row['sender_id'] as String;

  loadedMessages.add(
    ChatMessage(
      names[senderId] ?? 'Пользователь',
      row['content'] as String,
      colors[senderId] ?? moBlueDark,
      isSystem: row['is_system'] == true,
      createdAt: DateTime.parse(row['created_at']),
      senderId: senderId,
      replyToUserId: row['reply_to_user_id'] as String?,
    ),
  );
}

      if (!mounted) return;

      setState(() {
        messages
          ..clear()
          ..addAll(loadedMessages);
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка загрузки сообщений: $e')),
      );
    }
  }

  void subscribeToMessages() {
    messagesChannel = supabase
        .channel('public:messages:${widget.roomId}')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'room_id',
            value: widget.roomId,
          ),
          callback: (payload) {
            if (!mounted) return;
            loadMessages();
          },
        )
        .subscribe();
  }

          void subscribeToRoomAlerts() {
  final user = supabase.auth.currentUser;
  if (user == null) return;

  roomAlertsChannel = supabase.channel(
    'room_alerts:${widget.roomId}',
    opts: const RealtimeChannelConfig(private: true),
  );

  roomAlertsChannel!
      .onBroadcast(
        event: 'room_alert',
        callback: (payload) {
          if (!mounted) return;

          final raw = payload['payload'];
          final data = raw is Map
              ? Map<String, dynamic>.from(raw)
              : payload;

          final message = data['message']?.toString() ?? '';
          final type = data['type']?.toString() ?? '';
          final targetId =
              data['target_user_id']?.toString() ?? '';

          if (message.isEmpty) return;

          setState(() {
            roomEvents.add(
              ChatMessage(
                '',
                message,
                const Color(0xFF7895A8),
                isSystem: true,
                createdAt: DateTime.now(),
              ),
            );
          });

          if (type == 'warning' && targetId == user.id) {
            showDialog(
              context: context,
              barrierDismissible: false,
              builder: (dialogContext) {
                return Dialog(
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  insetPadding:
                      const EdgeInsets.symmetric(horizontal: 28),
                  child: Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: const Color(0xFF20252B),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: const Color(0xFFE53935),
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFE53935)
                              .withOpacity(0.18),
                          blurRadius: 22,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'ПРЕДУПРЕЖДЕНИЕ',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFFFF5252),
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          data['reason']?.toString().isNotEmpty == true
                              ? 'Вам вынесено предупреждение.\n\nПричина: ${data['reason']}'
                              : 'Вам вынесено предупреждение.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  const Color(0xFF319BC8),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(14),
                              ),
                              elevation: 0,
                            ),
                            onPressed: () {
                              Navigator.pop(dialogContext);
                            },
                            child: const Text(
                              'ОК',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          }
        },
      )
      .subscribe();
          }
void startRoomPresence() {
  final user = supabase.auth.currentUser;
  if (user == null || presenceInitialized) return;

  presenceInitialized = true;

  presenceChannel = supabase.channel(
    'room_presence_${widget.roomId}',
    opts: RealtimeChannelConfig(
      key: 'room_${widget.roomId}_${user.id}',
    ),
  );

  presenceChannel!
      .onPresenceSync((payload) {
        if (!mounted) return;

        updatePresenceUsers();
        presenceHasSynced = true;
      })
      .onPresenceJoin((payload) {
        if (!mounted) return;

        updatePresenceUsers();

        if (!presenceHasSynced) return;

        for (final presence in payload.newPresences) {
          final data = presence.payload;
          final userId = data['user_id']?.toString();

          if (userId == null || userId == user.id) continue;

          final nick =
              data['nick']?.toString() ?? 'Пользователь';
          final role = data['role']?.toString() ?? 'member';
          final statusText =
              role == 'owner' ? ' (админ)' : '';

          setState(() {
            roomEvents.add(
              ChatMessage(
                '',
                '$nick$statusText зашёл',
                const Color(0xFF7895A8),
                isSystem: true,
                createdAt: DateTime.now(),
              ),
            );
          });
        }
      })
      .onPresenceLeave((payload) {
        if (!mounted) return;

        updatePresenceUsers();

        if (!presenceHasSynced) return;

        for (final presence in payload.leftPresences) {
          final data = presence.payload;
          final userId = data['user_id']?.toString();

          if (userId == null || userId == user.id) continue;

          final nick =
              data['nick']?.toString() ?? 'Пользователь';
          final role = data['role']?.toString() ?? 'member';
          final statusText =
              role == 'owner' ? ' (админ)' : '';

          setState(() {
            roomEvents.add(
              ChatMessage(
                '',
                '$nick$statusText вышел',
                const Color(0xFF7895A8),
                isSystem: true,
                createdAt: DateTime.now(),
              ),
            );
          });
        }
      })
      .subscribe((status, error) async {
        if (status == RealtimeSubscribeStatus.subscribed) {
          await presenceChannel!.track({
            'user_id': user.id,
            'nick': widget.nick,
            'role': await AuthService.getUserRole() ?? 'member',
          });
        }
      });
}

  void updatePresenceUsers() {
    final channel = presenceChannel;
    if (channel == null || !mounted) return;

    final state = channel.presenceState();
    knownRoomUsers.clear();

    for (final entry in state) {
      for (final presence in entry.presences) {
        final data = presence.payload;
        final userId = data['user_id']?.toString();

        if (userId == null ||
            userId == supabase.auth.currentUser?.id) {
          continue;
        }

        knownRoomUsers[userId] = {
          'user_id': userId,
          'nick': data['nick']?.toString() ?? 'Пользователь',
          'role': data['role']?.toString() ?? 'member',
        };
      }
    }

    updateUsersNotifier();
  }

     Future<void> loadRoomMembers() async {
    final currentUserId = supabase.auth.currentUser?.id;
    try {
      final rows = await supabase
          .from('room_members')
          .select('user_id, role')
          .eq('room_id', widget.roomId);

      final userIds = rows
          .map((r) => r['user_id']?.toString())
          .where((id) => id != null && id != currentUserId)
          .cast<String>()
          .toList();

      knownRoomUsers.clear();

      if (userIds.isNotEmpty) {
        final profiles = await supabase
            .from('profiles')
            .select('id, username')
            .inFilter('id', userIds);

        final names = <String, String>{};
        for (final p in profiles) {
          names[p['id'].toString()] = p['username']?.toString() ?? 'Пользователь';
        }

        for (final r in rows) {
          final uid = r['user_id']?.toString();
          if (uid == null || uid == currentUserId) continue;
          knownRoomUsers[uid] = {
            'user_id': uid,
            'nick': names[uid] ?? 'Пользователь',
            'role': r['role']?.toString() ?? 'member',
          };
        }
      }

      updateUsersNotifier();
    } catch (e) {
      debugPrint('LOAD ROOM MEMBERS ERROR: $e');
    }
  }

  void updateUsersNotifier() {
    roomUsersNotifier.value = knownRoomUsers.values
        .map((user) => Map<String, dynamic>.from(user))
        .toList();
  }

  Future<void> leaveRoomExplicitly() async {
  final channel = presenceChannel;
  if (channel == null) return;

  try {
    await channel.untrack();
    await supabase.removeChannel(channel);
  } catch (e) {
    debugPrint('LEAVE PRESENCE ERROR: $e');
  }
    presenceChannel = null;
  presenceInitialized = false;
}
  
  @override
void dispose() {
     banCheckTimer?.cancel();
  if (messagesChannel != null) {
    supabase.removeChannel(messagesChannel!);
  }

  if (presenceChannel != null) {
    supabase.removeChannel(presenceChannel!);
  }
    
  if (roomAlertsChannel != null) {
    supabase.removeChannel(roomAlertsChannel!);
  }
    
  roomUsersNotifier.dispose();
  controller.dispose();
  scrollController.dispose();
  super.dispose();
}

  Future<void> send() async {
    final value = controller.text.trim();
    if (value.isEmpty) return;

    final user = supabase.auth.currentUser;
if (user == null) return;

final replyToId = replyToUserId;
replyToUserId = null;

controller.clear();
    try {
      await supabase.from('messages').insert({
        'room_id': widget.roomId,
        'sender_id': user.id,
        'content': value,
          'reply_to_user_id': replyToId,
      });

      await loadMessages();

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (scrollController.hasClients) {
          scrollController.animateTo(
            scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          );
        }
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка отправки сообщения: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = allChatItems;

    return Scaffold(
      body: SnowBackground(
        child: SafeArea(
          child: Column(
            children: [
              BlueHeader(
                title: widget.room,
              ),
              if (showWelcome)
                Container(
                  width: double.infinity,
                  color: const Color(0xFFE3F4FA),
                  padding:
                      const EdgeInsets.symmetric(vertical: 7, horizontal: 10),
                  child: Text(
                    'Добро пожаловать в ${widget.room}!',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: moBlueDark,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              Expanded(
                child: isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: moBlueDark,
                        ),
                      )
                    : ListView.builder(
                        controller: scrollController,
                        padding: const EdgeInsets.all(12),
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final item = items[index];
                          final replySpaceIndex = item.message.indexOf(' ');
final isReply = item.replyToUserId != null &&
    item.message.startsWith('@') &&
    replySpaceIndex > 1;

final replyNick = isReply
    ? item.message.substring(1, replySpaceIndex)
    : '';

final replyText = isReply
    ? item.message.substring(replySpaceIndex + 1)
    : '';

final currentUserId = supabase.auth.currentUser?.id;

final canSeeReplyHighlight = isReply &&
    (item.senderId == currentUserId ||
        item.replyToUserId == currentUserId);
                            
 Future<void> openMessageUserMenu() async {
  if (!roleLoaded) {
    await loadCurrentRole();
  }

  if (!mounted) return;

  final personId = item.senderId ?? '';

  if (personId.isEmpty) return;

  showUserActionsMenu(
    context,
    item.nick,
    personId,
    onReply: () {
      replyToUserId = personId;
      controller.text = '@${item.nick} ';
      controller.selection = TextSelection.collapsed(
        offset: controller.text.length,
      );
    },
    onPrivateMessage: () {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PrivateChatPage(
            otherUserId: personId,
            otherNick: item.nick,
          ),
        ),
      );
    },
    onProfile: () {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const ProfilePage(),
        ),
      );
    },
          onWarning: canModerate
        ? (reason) => sendWarning(personId, reason)
        : null,
      
          onBan: canModerate
        ? (durationMinutes, reason) =>
            sendBan(personId, durationMinutes, reason)
        : null,
  );
 }

return Padding(
  padding: const EdgeInsets.symmetric(vertical: 4),
  child: item.isSystem
      ? Text(
          item.message,
          textAlign: TextAlign.left,
          style: const TextStyle(
            color: const Color(0xFF7895A8),
            fontSize: 12,
            fontStyle: FontStyle.italic,
          ),
        )
      : isReply
          ? Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 8,
              ),
              decoration: canSeeReplyHighlight
                  ? BoxDecoration(
                    color: const Color(0xFF555555),
                      borderRadius: BorderRadius.circular(6),
                    )
                  : null,
              child: RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: '${item.nick}: ',
                      style: TextStyle(
                        color: item.color,
                        fontWeight: FontWeight.normal,
                        fontSize: 15,
                      ),
                    ),
                    TextSpan(
                      text: '$replyNick : ',
                      style: const TextStyle(
                        color: moBlueDark,
                        fontWeight: FontWeight.normal,
                        fontSize: 15,
                      ),
                    ),
                    TextSpan(
                      text: replyText,
                      style: TextStyle(
                        color: canSeeReplyHighlight
                            ? Colors.white
                            : Colors.black87,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
            )
    : RichText(
    text: TextSpan(
      children: [
          WidgetSpan(
  alignment: PlaceholderAlignment.baseline,
  baseline: TextBaseline.alphabetic,
  child: GestureDetector(
    onTap: openMessageUserMenu,
    child: Text(
      '${item.nick}: ',
      style: TextStyle(
        color: item.color,
        fontWeight: FontWeight.bold,
        fontSize: 15,
      ),
    ),
  ),
),
                  TextSpan(
                    text: item.message,
                    style: const TextStyle(
                      color: Colors.black87,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            ),
         );
      },
    ),
 ),
                           
              Container(
                color: Colors.white.withValues(alpha: 0.94),
                padding: const EdgeInsets.fromLTRB(8, 7, 8, 5),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => showEmojiPicker(context, (emoji) {
                        controller.text += emoji;
                        controller.selection = TextSelection.collapsed(
                          offset: controller.text.length,
                        );
                      }),
                      icon: const Icon(Icons.emoji_emotions,
                          color: moBlueDark),
                    ),
                    Expanded(
                      child: TextField(
                        controller: controller,
                        decoration: const InputDecoration(
                          hintText: 'Сообщение...',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                        onSubmitted: (_) => send(),
                      ),
                    ),
                    IconButton(
                      onPressed: send,
                      icon: const Icon(Icons.send, color: moGreen),
                    ),
                  ],
                ),
              ),
              Container(
                color: moBlueDark,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    
TextButton.icon(
  onPressed: () async {
  if (!roleLoaded) {
    await loadCurrentRole();
  }

  if (!mounted) return;

  showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) => PeoplePage(
        peopleNotifier: roomUsersNotifier,
        canModerate: canModerate,
         onWarning: (personId, reason) =>
         sendWarning(personId, reason),
          onBan: (personId, durationMinutes, reason) =>
    sendBan(personId, durationMinutes, reason),
        onReply: (personId, personNick) {
  replyToUserId = personId;
  controller.text = '@$personNick ';
  controller.selection = TextSelection.collapsed(
    offset: controller.text.length,
  );
},
        onPrivateMessage: (personId, personNick) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => PrivateChatPage(
                otherUserId: personId,
                otherNick: personNick,
              ),
            ),
          );
        },
      ),
    );
  },
  icon: const Icon(Icons.people, color: Colors.white),
  label: const Text(
    'Люди',
    style: TextStyle(color: Colors.white),
  ),
),

                                        TextButton.icon(
                      onPressed: () => showChatMenu(
                        context,
                        widget.nick,
                        onLeaveRoom: leaveRoomExplicitly,
                      ),
                      icon: const Icon(Icons.menu, color: Colors.white),
                      label: const Text('Меню',
                          style: TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


void showEmojiPicker(BuildContext context, ValueChanged<String> onSelect) {
  const emojis = ['😀', '😂', '😍', '😘', '😉', '😊', '😎', '😭', '❤️', '👍'];

  showModalBottomSheet(
    context: context,
    useSafeArea: true,
    builder: (_) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        child: Wrap(
          spacing: 12,
          runSpacing: 12,
          children: emojis
              .map((emoji) => InkWell(
                    onTap: () {
                      onSelect(emoji);
                      Navigator.pop(context);
                    },
                    child: Text(
                      emoji,
                      style: const TextStyle(fontSize: 30),
                    ),
                  ))
              .toList(),
        ),
      ),
    ),
  );
}


void showChatMenu(
  BuildContext context,
  String nick, {
  Future<void> Function()? onLeaveRoom,
}) {
  showModalBottomSheet(
    context: context,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheetContext) => Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF153B59),
            Color(0xFF102D46),
          ],
        ),
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
        border: Border(
          top: BorderSide(
            color: Color(0xFF75D9FF),
            width: 1.2,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFF75D9FF).withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 18),

              Row(
                children: [
                  const Icon(
                    Icons.grid_view_rounded,
                    color: Color(0xFF75D9FF),
                    size: 27,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Меню MoChat',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.ac_unit,
                    color: Color(0xFF75D9FF),
                    size: 23,
                  ),
                ],
              ),

              const SizedBox(height: 8),

              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'УПРАВЛЕНИЕ МЕССЕНДЖЕРОМ',
                  style: TextStyle(
                    color: Color(0xFF9BCDE5),
                    fontSize: 10,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              const SizedBox(height: 16),

              _menuItem(
                icon: Icons.mail_outline_rounded,
                title: 'Личные сообщения',
                onTap: () {
                  Navigator.pop(sheetContext);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          const PrivateMessagesListPage(),
                    ),
                  );
                },
              ),

              _menuItem(
                icon: Icons.meeting_room_rounded,
                title: 'Сменить комнату',
                onTap: () async {
                  Navigator.pop(sheetContext);

                  if (onLeaveRoom != null) {
                    await onLeaveRoom();
                  }

                  final role = await AuthService.getUserRole();
                  if (!context.mounted) return;

                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => RoomsPage(
                        nick: nick,
                        role: role,
                      ),
                    ),
                  );
                },
              ),

              _menuItem(
                icon: Icons.person_outline_rounded,
                title: 'Моя анкета',
                onTap: () {
                  Navigator.pop(sheetContext);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ProfilePage(),
                    ),
                  );
                },
              ),

              _menuItem(
                icon: Icons.language_rounded,
                title: 'Чат-портал',
                onTap: () {
                  Navigator.pop(sheetContext);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const PortalPage(),
                    ),
                  );
                },
              ),

              const SizedBox(height: 10),

              Container(
                height: 1,
                color: const Color(0xFF75D9FF).withValues(alpha: 0.25),
              ),

              const SizedBox(height: 12),

              _menuItem(
                icon: Icons.logout_rounded,
                title: 'Выход',
                danger: true,
                onTap: () async {
                  Navigator.pop(sheetContext);

                  if (onLeaveRoom != null) {
                    await onLeaveRoom();
                  }

                  await AuthService.logout();

                  if (!context.mounted) return;

                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(
                      builder: (_) => const LoginPage(),
                    ),
                    (route) => false,
                  );
                },
              ),

              const SizedBox(height: 5),

              const Text(
                'MoChat · Общение без границ',
                style: TextStyle(
                  color: Color(0xFF8CB9D0),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Widget _menuItem({
  required IconData icon,
  required String title,
  required VoidCallback onTap,
  bool danger = false,
}) {
  final background = danger
      ? const Color(0xFF263F55)
      : const Color(0xFF194767);

  final iconColor = danger
      ? const Color(0xFFFF9292)
      : const Color(0xFF75D9FF);

  final textColor = danger
      ? const Color(0xFFFFB5B5)
      : Colors.white;

  return Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: Material(
      color: background,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 15,
            vertical: 15,
          ),
          child: Row(
            children: [
              Icon(icon, color: iconColor, size: 23),
              const SizedBox(width: 13),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: danger
                    ? const Color(0xFFFF9292)
                    : const Color(0xFF8DBDD5),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}


class PrivateChatPage extends StatefulWidget {
  final String otherUserId;
  final String otherNick;

  const PrivateChatPage({
    super.key,
    required this.otherUserId,
    required this.otherNick,
  });

  @override
  State<PrivateChatPage> createState() => _PrivateChatPageState();
}

class _PrivateChatPageState extends State<PrivateChatPage> {
  final supabase = Supabase.instance.client;
  final controller = TextEditingController();
  final scrollController = ScrollController();

  late final String currentUserId;

  List<Map<String, dynamic>> privateMessages = [];
  RealtimeChannel? privateChannel;

  bool isLoading = true;
  bool isSending = false;

  @override
  void initState() {
    super.initState();

    currentUserId = supabase.auth.currentUser?.id ?? '';
    activePrivateChatUserId = widget.otherUserId;
      
    subscribeToPrivateMessages();
    loadPrivateMessages();
  }

  
Future<void> loadPrivateMessages() async {
  if (currentUserId.isEmpty) {
    if (mounted) {
      setState(() => isLoading = false);
    }
    return;
  }

  try {
    // Отмечаем входящие сообщения этого собеседника прочитанными.
    await supabase
        .from('private_messages')
        .update({
          'read_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('sender_id', widget.otherUserId)
        .eq('receiver_id', currentUserId)
        .isFilter('read_at', null);

    final sent = await supabase
        .from('private_messages')
        .select('id, sender_id, receiver_id, content, created_at, read_at')
        .eq('sender_id', currentUserId)
        .eq('receiver_id', widget.otherUserId);

    final received = await supabase
        .from('private_messages')
        .select('id, sender_id, receiver_id, content, created_at, read_at')
        .eq('sender_id', widget.otherUserId)
        .eq('receiver_id', currentUserId);

    final combined = <Map<String, dynamic>>[
      ...sent.map((row) => Map<String, dynamic>.from(row)),
      ...received.map((row) => Map<String, dynamic>.from(row)),
    ];

    combined.sort(
      (a, b) => DateTime.parse(a['created_at'].toString())
          .compareTo(DateTime.parse(b['created_at'].toString())),
    );

    if (!mounted) return;

    setState(() {
      privateMessages = combined;
      isLoading = false;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) {
        scrollController.jumpTo(
          scrollController.position.maxScrollExtent,
        );
      }
    });
  } catch (e) {
    if (!mounted) return;
    setState(() => isLoading = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Ошибка загрузки: $e')),
    );
  }
}

  void subscribeToPrivateMessages() {
    if (currentUserId.isEmpty) return;

    privateChannel = supabase
        .channel('private_chat_${currentUserId}_${widget.otherUserId}')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'private_messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'sender_id',
            value: currentUserId,
          ),
          callback: (payload) {
            if (mounted) loadPrivateMessages();
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'private_messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'receiver_id',
            value: currentUserId,
          ),
          callback: (payload) {
            if (mounted) loadPrivateMessages();
          },
        )
        .subscribe();
  }


Future<void> sendPrivateMessage() async {
  final value = controller.text.trim();

  if (value.isEmpty || isSending || currentUserId.isEmpty) return;

  setState(() => isSending = true);

  try {
    final inserted = await supabase
        .from('private_messages')
        .insert({
          'sender_id': currentUserId,
          'receiver_id': widget.otherUserId,
          'content': value,
        })
        .select('id, sender_id, receiver_id, content, created_at, read_at')
        .single();

    if (!mounted) return;

    final newMessage = Map<String, dynamic>.from(inserted);

    controller.clear();

    setState(() {
      final alreadyExists = privateMessages.any(
        (message) => message['id'] == newMessage['id'],
      );

      if (!alreadyExists) {
        privateMessages.add(newMessage);

        privateMessages.sort(
          (a, b) => DateTime.parse(a['created_at'].toString())
              .compareTo(DateTime.parse(b['created_at'].toString())),
        );
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Не удалось отправить: $e')),
    );
  } finally {
    if (mounted) {
      setState(() => isSending = false);
    }
  }
}


  Widget buildMessage(Map<String, dynamic> message) {
    final isMine = message['sender_id'] == currentUserId;

    final time = DateTime.parse(
      message['created_at'].toString(),
    ).toLocal();

    final timeText =
        '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}';

    return Align(
      alignment: isMine
          ? Alignment.centerRight
          : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        margin: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 5,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: isMine ? const Color(0xFF258DBD) : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(17),
            topRight: const Radius.circular(17),
            bottomLeft: Radius.circular(isMine ? 17 : 4),
            bottomRight: Radius.circular(isMine ? 4 : 17),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.blueGrey.withValues(alpha: 0.10),
              blurRadius: 5,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              message['content']?.toString() ?? '',
              style: TextStyle(
                color: isMine
                    ? Colors.white
                    : const Color(0xFF263D4C),
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  timeText,
                  style: TextStyle(
                    color: isMine
                        ? Colors.white70
                        : Colors.blueGrey,
                    fontSize: 11,
                  ),
                ),
                if (isMine) ...[
                  const SizedBox(width: 4),
                  Icon(
                    Icons.done_all,
                    size: 14,
                    color: Colors.white70,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    controller.dispose();
    scrollController.dispose();

    if (privateChannel != null) {
      unawaited(supabase.removeChannel(privateChannel!));
    }
      
    if (activePrivateChatUserId == widget.otherUserId) {
  activePrivateChatUserId = null;
    }
      
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEAF5FC),
      body: SnowBackground(
        child: SafeArea(
          child: Column(
            children: [
              Container(
                height: 66,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                color: const Color(0xFF258DBD),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.arrow_back,
                        color: Colors.white,
                      ),
                    ),
                    const CircleAvatar(
                      radius: 21,
                      backgroundColor: Color(0xFFD8EFFB),
                      child: Icon(
                        Icons.person,
                        color: Color(0xFF247FA9),
                        size: 25,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.otherNick,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Text(
                            'Личные сообщения',
                            style: TextStyle(
                              color: Color(0xFFD9F1FF),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.more_vert,
                      color: Colors.white,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFF258DBD),
                        ),
                      )
                    : privateMessages.isEmpty
                        ? const Center(
                            child: Text(
                              'Начните общение!',
                              style: TextStyle(
                                color: Color(0xFF64859A),
                                fontSize: 16,
                              ),
                            ),
                          )
                        : ListView.builder(
                            controller: scrollController,
                            padding: const EdgeInsets.symmetric(
                              vertical: 12,
                            ),
                            itemCount: privateMessages.length,
                            itemBuilder: (context, index) {
                              return buildMessage(
                                privateMessages[index],
                              );
                            },
                          ),
              ),
              Container(
                color: Colors.white.withValues(alpha: 0.97),
                padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF5F8),
                          borderRadius: BorderRadius.circular(25),
                        ),
                        child: TextField(
                          controller: controller,
                          minLines: 1,
                          maxLines: 4,
                          decoration: const InputDecoration(
                            hintText: 'Личное сообщение...',
                            hintStyle: TextStyle(
                              color: Color(0xFF8295A1),
                            ),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 17,
                              vertical: 12,
                            ),
                          ),
                          onSubmitted: (_) => sendPrivateMessage(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Material(
                      color: const Color(0xFF247FA9),
                      shape: const CircleBorder(),
                      child: IconButton(
                        onPressed: isSending
                            ? null
                            : sendPrivateMessage,
                        icon: const Icon(
                          Icons.send,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
void showUserActionsMenu(
  BuildContext context,
  String personNick,
  String personId, {
  required VoidCallback onReply,
  required VoidCallback onPrivateMessage,
  required VoidCallback onProfile,
Future<void> Function(String reason)? onWarning,
Future<void> Function(int? durationMinutes, String reason)? onBan,
bool closeParent = false,
}) {
  showDialog(
    context: context,
    builder: (menuContext) => AlertDialog(
      backgroundColor: const Color(0xFFF4FAFE),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      title: Text(
        personNick,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: moBlueDark,
          fontWeight: FontWeight.bold,
        ),
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 8,
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.reply, color: moBlueDark),
            title: const Text('Ответить'),
            onTap: () {
              Navigator.pop(menuContext);
              if (closeParent) Navigator.pop(context);
              onReply();
            },
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(
              Icons.mail_outline,
              color: moBlueDark,
            ),
            title: const Text('Личное сообщение'),
            onTap: () {
              Navigator.pop(menuContext);
              if (closeParent) Navigator.pop(context);
              onPrivateMessage();
            },
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(
              Icons.person_outline,
              color: moBlueDark,
            ),
            title: const Text('Анкета'),
            onTap: () {
              Navigator.pop(menuContext);
              if (closeParent) Navigator.pop(context);
              onProfile();
            },
          ),
          if (onWarning != null) ...[
            const Divider(height: 1),
            ListTile(
              leading: const Icon(
                Icons.warning_amber_rounded,
                color: Colors.orange,
              ),
              title: const Text('Предупреждение'),
              onTap: () async {
                Navigator.pop(menuContext);

                final controller = TextEditingController();

                final reason = await showDialog<String>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: const Text('Причина предупреждения'),
                    content: TextField(
                      controller: controller,
                      autofocus: true,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText: 'Укажите причину...',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () {
                          Navigator.pop(dialogContext);
                        },
                        child: const Text('Отмена'),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          final value = controller.text.trim();

                          if (value.isNotEmpty) {
                            Navigator.pop(dialogContext, value);
                          }
                        },
                        child: const Text('Отправить'),
                      ),
                    ],
                  ),
                );

                controller.dispose();

                if (reason != null && reason.isNotEmpty) {
                  await onWarning(reason);
                }
              },
            ),
          ],
                     if (onBan != null) ...[
            const Divider(height: 1),
            ListTile(
              leading: const Icon(
                Icons.gavel,
                color: Colors.red,
              ),
              title: const Text(
                'Заблокировать',
                style: TextStyle(color: Colors.red),
              ),
              onTap: () async {
                Navigator.pop(menuContext);

                final controller = TextEditingController();
                String selectedDuration = '5';

                final result = await showDialog<Map<String, dynamic>>(
                  context: context,
                  builder: (dialogContext) => StatefulBuilder(
                    builder: (context, setDialogState) => AlertDialog(
                      title: const Text('Блокировка пользователя'),
                      content: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          DropdownButtonFormField<String>(
                            value: selectedDuration,
                            decoration: const InputDecoration(
                              labelText: 'Срок блокировки',
                              border: OutlineInputBorder(),
                            ),
                            items: const [
                              DropdownMenuItem(value: '5', child: Text('5 минут')),
                              DropdownMenuItem(value: '10', child: Text('10 минут')),
                              DropdownMenuItem(value: '30', child: Text('30 минут')),
                              DropdownMenuItem(value: '60', child: Text('1 час')),
                              DropdownMenuItem(value: '300', child: Text('5 часов')),
                              DropdownMenuItem(value: 'permanent', child: Text('Навсегда')),
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                setDialogState(() {
                                  selectedDuration = value;
                                });
                              }
                            },
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: controller,
                            autofocus: true,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              labelText: 'Причина блокировки',
                              hintText: 'Укажите причину...',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ],
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(dialogContext),
                          child: const Text('Отмена'),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () {
                            final reason = controller.text.trim();

                            if (reason.isEmpty) return;

                            Navigator.pop(dialogContext, {
                              'duration': selectedDuration == 'permanent'
                                  ? null
                                  : int.parse(selectedDuration),
                              'reason': reason,
                            });
                          },
                          child: const Text('Заблокировать'),
                        ),
                      ],
                    ),
                  ),
                );

                controller.dispose();

                if (result != null) {
                  await onBan!(
                    result['duration'] as int?,
                    result['reason'] as String,
                  );
                }
              },
            ),
          ], 
        ],
      ),
    ),
  );
}
class PeoplePage extends StatelessWidget {
  final ValueNotifier<List<Map<String, dynamic>>> peopleNotifier;
  final void Function(String userId, String nick) onReply;
  final void Function(String userId, String nick) onPrivateMessage;
  final bool canModerate;
  final Future<void> Function(String userId, String reason)? onWarning;
    final Future<void> Function(
  String userId,
  int? durationMinutes,
  String reason,
)? onBan;
    const PeoplePage({
    super.key,
    required this.peopleNotifier,
    required this.onReply,
    required this.onPrivateMessage,
    this.canModerate = false,
    this.onWarning,
    this.onBan,
  });
    
  void openUserActions(
  BuildContext context,
  String personNick,
  String personId,
) {
  showUserActionsMenu(
    context,
    personNick,
    personId,
    closeParent: true,
    onReply: () => onReply(personId, personNick),
    onPrivateMessage: () =>
        onPrivateMessage(personId, personNick),
    onProfile: () {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const ProfilePage(),
        ),
      );
    },
         onWarning: canModerate && onWarning != null
        ? (reason) => onWarning!(personId, reason)
        : null,
      
          onBan: canModerate && onBan != null
        ? (durationMinutes, reason) =>
            onBan!(personId, durationMinutes, reason)
        : null,
  );
  }         
  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: EdgeInsets.symmetric(
        horizontal: screenWidth * 0.08,
        vertical: screenHeight * 0.08,
      ),
      child: Container(
        width: screenWidth * 0.84,
        decoration: BoxDecoration(
          color: const Color(0xFFF4FAFE),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: moBlue.withValues(alpha: 0.65),
            width: 1.3,
          ),
        ),
        child: ValueListenableBuilder<List<Map<String, dynamic>>>(
          valueListenable: peopleNotifier,
          builder: (context, people, child) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Люди в комнате',
                          style: TextStyle(
                            color: moBlueDark,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(
                          Icons.close,
                          color: moBlueDark,
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(
                  height: 1,
                  color: moBlue.withValues(alpha: 0.35),
                ),
                if (people.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(28),
                    child: Text(
                      'Пока никого нет',
                      style: TextStyle(
                        color: moBlueDark,
                        fontSize: 16,
                      ),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: screenHeight * 0.68,
                    ),
                    child: ListView(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      children: people.map((person) {
                        final personNick =
                            person['nick']?.toString() ?? 'Без имени';

                            return ListTile(
  leading: const CircleAvatar(
    backgroundColor: moBlue,
    child: Icon(
      Icons.person,
      color: Colors.white,
    ),
  ),
  title: Text(
    personNick,
    style: const TextStyle(
      color: moBlueDark,
      fontSize: 16,
      fontWeight: FontWeight.w600,
    ),
  ),
  trailing: const Icon(
    Icons.chevron_right,
    color: moBlueDark,
  ),
  onTap: () {
    final personId = person['user_id']?.toString() ?? '';

    if (personId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Не удалось определить ID пользователя'),
        ),
      );
      return;
    }

    openUserActions(context, personNick, personId);
                          },
                        );
                      }).toList(),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}


class PrivateMessagesListPage extends StatefulWidget {
  const PrivateMessagesListPage({super.key});

  @override
  State<PrivateMessagesListPage> createState() =>
      _PrivateMessagesListPageState();
}

class _PrivateMessagesListPageState
    extends State<PrivateMessagesListPage> {
  final supabase = Supabase.instance.client;

  List<Map<String, dynamic>> conversations = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadConversations();
  }

  
Future<void> loadConversations() async {
  final currentUserId = supabase.auth.currentUser?.id ?? '';

  if (currentUserId.isEmpty) {
    if (mounted) setState(() => isLoading = false);
    return;
  }

  try {
    final rows = await supabase
        .from('private_messages')
        .select('sender_id, receiver_id, content, created_at, read_at')
        .or('sender_id.eq.$currentUserId,receiver_id.eq.$currentUserId')
        .order('created_at', ascending: false);

    final latestByUser = <String, Map<String, dynamic>>{};
    final unreadCounts = <String, int>{};

    for (final row in rows) {
      final senderId = row['sender_id'].toString();
      final receiverId = row['receiver_id'].toString();

      final otherUserId =
          senderId == currentUserId ? receiverId : senderId;

      if (otherUserId == currentUserId) continue;

      // Считаем только входящие непрочитанные сообщения.
      if (receiverId == currentUserId && row['read_at'] == null) {
        unreadCounts[otherUserId] =
            (unreadCounts[otherUserId] ?? 0) + 1;
      }

      latestByUser.putIfAbsent(otherUserId, () {
        return {
          'user_id': otherUserId,
          'content': row['content']?.toString() ?? '',
          'created_at': row['created_at'].toString(),
        };
      });
    }

    final userIds = latestByUser.keys.toList();
    final names = <String, String>{};

    if (userIds.isNotEmpty) {
      final profiles = await supabase
          .from('profiles')
          .select('id, username')
          .inFilter('id', userIds);

      for (final profile in profiles) {
        names[profile['id'].toString()] =
            profile['username']?.toString() ?? 'Пользователь';
      }
    }

    final result = latestByUser.values.map((conversation) {
      final userId = conversation['user_id'].toString();

      return {
        ...conversation,
        'nick': names[userId] ?? 'Пользователь',
        'unread_count': unreadCounts[userId] ?? 0,
      };
    }).toList();

    if (!mounted) return;

    setState(() {
      conversations = result;
      isLoading = false;
    });
  } catch (e) {
    if (!mounted) return;

    setState(() => isLoading = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Ошибка загрузки переписок: $e'),
      ),
    );
  }
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SnowBackground(
        child: SafeArea(
          child: Column(
            children: [
              BlueHeader(
                title: 'Личные сообщения',
                onBack: () => Navigator.pop(context),
              ),
              Expanded(
                child: isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: moBlueDark,
                        ),
                      )
                    : conversations.isEmpty
                        ? const Center(
                            child: Text(
                              'У вас пока нет переписок',
                              style: TextStyle(
                                color: moBlueDark,
                                fontSize: 16,
                              ),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: loadConversations,
                            child: ListView.separated(
                              padding: const EdgeInsets.symmetric(
                                vertical: 8,
                              ),
                              itemCount: conversations.length,
                              separatorBuilder: (_, __) =>
                                  const Divider(
                                height: 1,
                                indent: 72,
                                color: Color(0xFFD4E5EF),
                              ),
                              itemBuilder: (context, index) {
                                final conversation =
                                    conversations[index];

                                final userId =
                                    conversation['user_id'].toString();

                                final nick =
                                    conversation['nick'].toString();
                                  
                                  final unreadCount =
                                     (conversation['unread_count'] as int?) ?? 0;

                                return Container(
                                  color: Colors.white.withValues(
                                    alpha: 0.92,
                                  ),
                                  child: ListTile(
                                    contentPadding:
                                        const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 5,
                                    ),
                                    leading: const CircleAvatar(
                                      radius: 25,
                                      backgroundColor: moBlue,
                                      child: Icon(
                                        Icons.person,
                                        color: Colors.white,
                                        size: 27,
                                      ),
                                    ),
                                    title: Text(
                                      nick,
                                      style: const TextStyle(
                                        color: moBlueDark,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    subtitle: Text(
                                      conversation['content'].toString(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.blueGrey,
                                        fontSize: 13,
                                      ),
                                    ),
                                    
trailing: Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    if (unreadCount > 0)
      Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 8,
          vertical: 4,
        ),
        decoration: const BoxDecoration(
          color: Colors.red,
          shape: BoxShape.circle,
        ),
        child: Text(
          unreadCount > 99 ? '99+' : unreadCount.toString(),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    const SizedBox(width: 8),
    const Icon(
      Icons.chevron_right,
      color: moBlueDark,
    ),
  ],
),

                                    onTap: () async {
                                      await Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => PrivateChatPage(
                                            otherUserId: userId,
                                            otherNick: nick,
                                          ),
                                        ),
                                      );

                                      if (mounted) {
                                        loadConversations();
                                      }
                                    },
                                  ),
                                );
                              },
                            ),
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


class PortalPage extends StatelessWidget {
  const PortalPage({super.key});

  @override
  Widget build(BuildContext context) {
    final items = [
      _PortalItem(Icons.face, 'Аватары'),
      _PortalItem(Icons.card_giftcard, 'Подарки'),
      _PortalItem(Icons.stars, 'Авторитет'),
      _PortalItem(Icons.workspace_premium, 'VIP'),
      _PortalItem(Icons.people, 'Друзья'),
      _PortalItem(Icons.favorite, 'ЗАГС'),
    ];
    return Scaffold(
      body: SnowBackground(
        child: SafeArea(
          child: Column(
            children: [
              BlueHeader(
                title: 'Чат-портал',
                onBack: () => Navigator.pop(context),
              ),
              Container(
                margin: const EdgeInsets.all(12),
                padding: const EdgeInsets.all(14),
                color: Colors.white.withValues(alpha: 0.92),
                child: const Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: moBlue,
                      child: Icon(Icons.person, color: Colors.white, size: 32),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Гость',
                              style: TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.bold)),
                          Text('Авторитет: 0  •  Баланс: 0'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, color: moBlueDark),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return Container(
                      color: Colors.white.withValues(alpha: 0.9),
                      child: ListTile(
                        leading: Icon(item.icon, color: moBlueDark),
                        title: Text(item.title,
                            style: const TextStyle(
                                color: moBlueDark, fontSize: 17)),
                        trailing: const Icon(Icons.chevron_right,
                            color: Colors.grey),
                        onTap: () => showMessage(
                            context, 'Раздел «${item.title}» будет подключён позже'),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
class _PortalItem {
  final IconData icon;
  final String title;
  const _PortalItem(this.icon, this.title);
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SnowBackground(
        child: SafeArea(
          child: Column(
            children: [
              BlueHeader(
                title: 'Анкета пользователя',
                onBack: () => Navigator.pop(context),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    Container(
                      color: Colors.white.withValues(alpha: 0.92),
                      padding: const EdgeInsets.all(16),
                      child: const Column(
                        children: [
                          CircleAvatar(
                            radius: 42,
                            backgroundColor: moBlue,
                            child: Icon(Icons.person,
                                color: Colors.white, size: 48),
                          ),
                          SizedBox(height: 8),
                          Text('Гость',
                              style: TextStyle(
                                  color: moBlueDark,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold)),
                          SizedBox(height: 14),
                          ProfileInfoRow(
                              icon: Icons.cake,
                              title: 'Дата рождения',
                              value: 'Не указана'),
                          ProfileInfoRow(
                              icon: Icons.info_outline,
                              title: 'О себе',
                              value: 'Информация пока не добавлена'),
                          ProfileInfoRow(
                              icon: Icons.favorite,
                              title: 'ЗАГС',
                              value: 'Не состоит в браке'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    _ProfileAction(
                        icon: Icons.person_add_alt_1,
                        title: 'Добавить в друзья'),
                    _ProfileAction(
                        icon: Icons.card_giftcard, title: 'Подарить подарок'),
                    _ProfileAction(
                        icon: Icons.face, title: 'Подарить аватар'),
                    _ProfileAction(
                        icon: Icons.stars, title: 'Подарить авторитет'),
                    _ProfileAction(
                        icon: Icons.favorite, title: 'Предложить брак'),
                    _ProfileAction(
                        icon: Icons.photo_library, title: 'Фотографии'),
                    _ProfileAction(
                        icon: Icons.comment, title: 'Комментарии'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ProfileInfoRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  const ProfileInfoRow({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: moBlueDark, size: 20),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        color: moBlueDark, fontWeight: FontWeight.bold)),
                Text(value, style: const TextStyle(color: Colors.black87)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileAction extends StatelessWidget {
  final IconData icon;
  final String title;
  const _ProfileAction({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 5),
      color: Colors.white.withValues(alpha: 0.92),
      child: ListTile(
        leading: Icon(icon, color: moBlueDark),
        title: Text(title, style: const TextStyle(color: moBlueDark)),
        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
        onTap: () => showMessage(context, 'Раздел «$title» будет добавлен позже'),
      ),
    );
  }
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
  );
}
void showSettings(BuildContext context) {
  Color selectedColor = const Color(0xFF319BC8);

  final colors = <Color>[
    const Color(0xFF319BC8),
    const Color(0xFFE53935),
    const Color(0xFF43A047),
    const Color(0xFF9C27B0),
    const Color(0xFFFF9800),
    const Color(0xFFFF4081),
    const Color(0xFF00ACC1),
    const Color(0xFF3949AB),
    const Color(0xFF795548),
    const Color(0xFF607D8B),
    const Color(0xFF212121),
    const Color(0xFFFFD700),
  ];

  showDialog(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Настройки MoChat'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Выбери цвет ника'),
                const SizedBox(height: 15),
                Text(
                  'Твой ник',
                  style: TextStyle(
                    color: selectedColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
                const SizedBox(height: 15),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: colors.map((color) {
                    return GestureDetector(
                      onTap: () {
                        setDialogState(() {
                          selectedColor = color;
                        });
                      },
                      child: CircleAvatar(
                        backgroundColor: color,
                        child: selectedColor == color
                            ? const Icon(
                                Icons.check,
                                color: Colors.white,
                              )
                            : null,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Отмена'),
              ),
              ElevatedButton(
                onPressed: () async {
                  await secureStorage.write(
                    key: 'pending_nickname_color',
                    value: selectedColor.value
                        .toRadixString(16)
                        .padLeft(8, '0'),
                  );

                  if (!dialogContext.mounted) return;
                  Navigator.pop(dialogContext);

                  showMessage(
                    context,
                    'Цвет выбран!',
                  );
                },
                child: const Text('Сохранить'),
              ),
            ],
          );
        },
      );
    },
  );
}

Future<void> applyPendingNicknameColor() async {
  final pendingColor = await secureStorage.read(
    key: 'pending_nickname_color',
  );

  if (pendingColor == null) return;

  final userId = Supabase.instance.client.auth.currentUser?.id;

  if (userId == null) return;

  await Supabase.instance.client
      .from('profiles')
      .update({
        'nickname_color': pendingColor,
      })
      .eq('id', userId);

  await secureStorage.delete(
    key: 'pending_nickname_color',
  );
}

