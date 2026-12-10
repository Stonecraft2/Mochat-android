
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'supabase_config.dart';
import 'auth_service.dart';

const secureStorage = FlutterSecureStorage();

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
        builder: (_) => RoomsPage(
          nick: nick,
          role: role,
        ),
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
      await applyPendingNicknameColor();

      if (remember) {
        await secureStorage.write(
          key: 'saved_nick',
          value: nick,
        );

        await secureStorage.write(
          key: 'saved_password',
          value: password,
        );
      } else {
        await secureStorage.delete(key: 'saved_nick');
        await secureStorage.delete(key: 'saved_password');
      }

      final role = await AuthService.getUserRole();

      if (role == 'owner') {
        print('Главный администратор вошёл');
      }

      if (!mounted) return;

      final savedRoomId = await secureStorage.read(
        key: 'last_room_id_$nick',
      );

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SnowBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 24,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 18),

                    const Text(
                      'MoChat',
                      style: TextStyle(
                        fontSize: 38,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF287FA8),
                        letterSpacing: 2,
                        shadows: [
                          Shadow(
                            color: Colors.white,
                            blurRadius: 16,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      'ТВОЁ ПРОСТРАНСТВО ОБЩЕНИЯ',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        letterSpacing: 2,
                        color: moBlueDark.withValues(alpha: 0.8),
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    const SizedBox(height: 32),

                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.62),
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.9),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: moBlueDark.withValues(alpha: 0.12),
                            blurRadius: 28,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          const Text(
                            'С возвращением!',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF287FA8),
                            ),
                          ),

                          const SizedBox(height: 8),

                          Text(
                            'Войди в свой аккаунт',
                            style: TextStyle(
                              fontSize: 14,
                              color: moBlueDark.withValues(alpha: 0.75),
                            ),
                          ),

                          const SizedBox(height: 26),

                          TextField(
                            controller: nickController,
                            enabled: !loading,
                            decoration: InputDecoration(
                              labelText: 'Ваш ник',
                              filled: true,
                              fillColor: Colors.white.withValues(alpha: 0.72),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 17,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide(
                                  color: moBlueDark.withValues(alpha: 0.25),
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide(
                                  color: moBlueDark.withValues(alpha: 0.25),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: const BorderSide(
                                  color: moBlueDark,
                                  width: 1.6,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 16),

                          TextField(
                            controller: passwordController,
                            enabled: !loading,
                            obscureText: true,
                            decoration: InputDecoration(
                              labelText: 'Пароль',
                              filled: true,
                              fillColor: Colors.white.withValues(alpha: 0.72),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 17,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide(
                                  color: moBlueDark.withValues(alpha: 0.25),
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide(
                                  color: moBlueDark.withValues(alpha: 0.25),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: const BorderSide(
                                  color: moBlueDark,
                                  width: 1.6,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 8),

                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            value: remember,
                            activeColor: moBlueDark,
                            onChanged: loading
                                ? null
                                : (value) => setState(
                                      () => remember = value ?? false,
                                    ),
                            title: const Text(
                              'Запомнить пароль',
                              style: TextStyle(fontSize: 14),
                            ),
                            controlAffinity: ListTileControlAffinity.leading,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 22),

                    if (loading)
                      const Padding(
                        padding: EdgeInsets.all(12),
                        child: CircularProgressIndicator(),
                      ),

                    LoginAction(
                      title: 'Войти',
                      icon: Icons.check_circle,
                      color: moGreen,
                      onTap: enter,
                    ),

                    LoginAction(
                      title: 'Регистрация',
                      icon: Icons.person_add,
                      color: moBlueDark,
                      onTap: register,
                    ),

                    LoginAction(
                      title: 'Настройки',
                      icon: Icons.settings,
                      color: moBlueDark,
                      onTap: () => showSettings(context),
                    ),

                    LoginAction(
                      title: 'Выйти',
                      icon: Icons.cancel,
                      color: moRed,
                      onTap: () => showMessage(
                        context,
                        'Добро пожаловать в MoChat!',
                      ),
                    ),

                    const SizedBox(height: 18),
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

class LoginAction extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const LoginAction({
    super.key,
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool isMain = title == 'Войти';

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 6,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Ink(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              vertical: 16,
              horizontal: 22,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isMain
                    ? const [
                        Color(0xFF55B9E5),
                        Color(0xFF278DBD),
                      ]
                    : [
                        Colors.white.withValues(alpha: 0.88),
                        const Color(0xFFE7F7FD).withValues(alpha: 0.92),
                      ],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isMain
                    ? Colors.white.withValues(alpha: 0.8)
                    : color.withValues(alpha: 0.3),
                width: 1.3,
              ),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(
                    alpha: isMain ? 0.28 : 0.10,
                  ),
                  blurRadius: isMain ? 18 : 10,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Center(
              child: Text(
                title,
                style: TextStyle(
                  color: isMain ? Colors.white : color,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                ),
              ),
            ),
          ),
        ),
      ),
    );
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

                                                                                                          return (data as List)
                                                                                                                  .map((room) => RoomInfo.fromMap(room))
                                                                                                                          .toList();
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
      'role': 'member',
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
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            '${room.online}',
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
  const ChatMessage(this.nick, this.message, this.color);
}

class ChatPage extends StatefulWidget {
  final String nick;
  final String room;
  final String roomId;

  const ChatPage({
    super.key,
    required this.nick,
    required this.room,
    required this.roomId,
  });

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final supabase = Supabase.instance.client;

dynamic messagesSubscription;
dynamic presenceChannel;

final controller = TextEditingController();
final scrollController = ScrollController();

  final messages = <ChatMessage>[];
  final ValueNotifier<List<Map<String, dynamic>>> roomUsersNotifier =
    ValueNotifier([]);
  bool isLoading = true;
  bool showWelcome = true;

  @override
void initState() {
  super.initState();
  Future.delayed(const Duration(seconds: 30), () {
  if (!mounted) return;

  setState(() {
    showWelcome = false;
  });
});


  loadMessages();
  subscribeToMessages();
  joinRoomPresence();
}

  
Future<void> loadMessages() async {
  try {
    final data = await supabase
        .from('messages')
        .select('sender_id, content')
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

        names[id] =
            profile['username'] as String? ?? 'Пользователь';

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
  messagesSubscription = supabase
      .from('messages')
      .stream(primaryKey: ['id'])
      .eq('room_id', widget.roomId)
      .listen((data) {
        if (!mounted) return;
        loadMessages();
      });
      }
   joinRoomPresence() {
  presenceChannel = supabase.channel(
    'room_presence_${widget.roomId}',
  );

  presenceChannel
      
.onPresenceSync((payload) {
  if (!mounted) return;

  try {
    final allPresences = <dynamic>[];

for (final state in presenceChannel.presenceState()) {
  allPresences.addAll(state.presences);
}

    final firstPayload = allPresences.isNotEmpty
        ? Map<String, dynamic>.from(
            allPresences.first.payload,
          )
        : <String, dynamic>{};

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Всего Presence: ${allPresences.length}; '
          'поля: ${firstPayload.keys.join(", ")}',
        ),
      ),
    );

    final currentUserId =
        supabase.auth.currentUser?.id;

    final usersById =
        <String, Map<String, dynamic>>{};

    for (final state in presenceChannel.presenceState()) {
      for (final presence in state.presences) {
        final user = Map<String, dynamic>.from(
          presence.payload,
        );

        final userId = user['user_id']?.toString();

        if (userId == null || userId == currentUserId) {
          continue;
        }

        usersById[userId] = user;
      }
    }

    roomUsersNotifier.value = usersById.values.toList();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Найдено пользователей: ${usersById.length}',
        ),
      ),
    );
  } catch (e, stackTrace) {
    debugPrint('PRESENCE ERROR: $e');
    debugPrint('$stackTrace');

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Ошибка проверки Presence: $e'),
        duration: const Duration(seconds: 6),
      ),
    );
  }
})
    
      .subscribe((status, error) async {
  if (status == RealtimeSubscribeStatus.subscribed) {
    final result = await presenceChannel.track({
      'user_id': supabase.auth.currentUser!.id,
      'nick': widget.nick,
      'room_id': widget.roomId,
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
  SnackBar(
    content: Text('Результат track: $result'),
  ),
);
  } else {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Ошибка Presence: $status — $error'),
      ),
    );
  }
});
  }    

    @override
void dispose() {
  if (messagesSubscription != null) {
    messagesSubscription.cancel();
  }

  if (presenceChannel != null) {
    presenceChannel.untrack();
    supabase.removeChannel(presenceChannel);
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

    controller.clear();

    try {
      await supabase.from('messages').insert({
        'room_id': widget.roomId,
        'sender_id': user.id,
        'content': value,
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
  padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 10),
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
                        itemCount: messages.length,
                        itemBuilder: (context, index) {
                          final item = messages[index];
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: RichText(
                              text: TextSpan(
                                children: [
                                  TextSpan(
                                    text: '${item.nick}: ',
                                    style: TextStyle(
                                      color: item.color,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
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
  onPressed: () {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) => PeoplePage(
        peopleNotifier: roomUsersNotifier,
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
                      onPressed: () => showChatMenu(context, widget.nick),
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

void showChatMenu(BuildContext context, String nick) {
  showModalBottomSheet(
    context: context,
    useSafeArea: true,
    builder: (sheetContext) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.meeting_room),
              title: const Text('Сменить комнату'),
              onTap: () async {
                Navigator.pop(sheetContext);

                final role = await AuthService.getUserRole();

                if (!context.mounted) return;

                Navigator.push(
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
            ListTile(
              leading: const Icon(Icons.store),
              title: const Text('Чат-портал'),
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
            ListTile(
              leading: const Icon(Icons.person),
              title: const Text('Моя анкета'),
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
          ],
        ),
      ),
    ),
  );
}


class PeoplePage extends StatelessWidget {
  final ValueNotifier<List<Map<String, dynamic>>> peopleNotifier;

  const PeoplePage({
    super.key,
    required this.peopleNotifier,
  });

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: EdgeInsets.symmetric(
        horizontal: screenWidth * 0.125,
        vertical: screenHeight * 0.08,
      ),
      child: Container(
        width: screenWidth * 0.75,
        decoration: BoxDecoration(
          color: const Color(0xFFF4FAFE),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: moBlue.withValues(alpha: 0.65),
            width: 1.3,
          ),
          boxShadow: [
            BoxShadow(
              color: moBlueDark.withValues(alpha: 0.18),
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ValueListenableBuilder<List<Map<String, dynamic>>>(
          valueListenable: peopleNotifier,
          builder: (context, people, child) {
            return AnimatedSize(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              child: Column(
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
                          return ListTile(
                            leading: const CircleAvatar(
                              backgroundColor: moBlue,
                              child: Icon(
                                Icons.person,
                                color: Colors.white,
                              ),
                            ),
                            title: Text(
                              person['nick']?.toString() ?? 'Без имени',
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
                              Navigator.pop(context);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const ProfilePage(),
                                ),
                              );
                            },
                          );
                        }).toList(),
                      ),
                    ),
                ],
              ),
            );
          },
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

