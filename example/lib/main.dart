import 'package:alternate_app_icon/alternate_app_icon.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

const String _notificationIcon = 'ic_notification';

final FlutterLocalNotificationsPlugin _notifications =
    FlutterLocalNotificationsPlugin();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _notifications.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings(_notificationIcon),
      iOS: DarwinInitializationSettings(),
    ),
  );
  runApp(
    const MaterialApp(debugShowCheckedModeBanner: false, home: IconScreen()),
  );
}

/// Lists the icons of the app and changes the current one.
class IconScreen extends StatefulWidget {
  /// Creates the icon screen.
  const IconScreen({super.key});

  @override
  State<IconScreen> createState() => _IconScreenState();
}

class _IconScreenState extends State<IconScreen> {
  List<String> _icons = const [];
  String? _current;
  String _status = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('alternate_app_icon')),
      body: ListView(
        children: [
          ListTile(title: Text('Current: ${_current ?? 'primary'}')),
          _IconTile(
            name: null,
            isCurrent: _current == null,
            onSelected: _select,
          ),
          for (final String icon in _icons)
            _IconTile(
              name: icon,
              isCurrent: _current == icon,
              onSelected: _select,
            ),
          ListTile(title: Text(_status)),
          ListTile(
            leading: const Icon(Icons.timer),
            title: const Text('Switch the icon in 5 s'),
            onTap: _switchLater,
          ),
          ListTile(
            leading: const Icon(Icons.photo_library),
            title: const Text('Pick a photo'),
            onTap: () => _pickPhoto(ImageSource.gallery),
          ),
          ListTile(
            leading: const Icon(Icons.photo_camera),
            title: const Text('Take a photo'),
            onTap: () => _pickPhoto(ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.notifications),
            title: const Text('Show a notification'),
            onTap: _showNotification,
          ),
        ],
      ),
    );
  }

  Future<void> _load() async {
    try {
      final List<String> icons = await AlternateAppIcon.availableIcons();
      final String? current = await AlternateAppIcon.currentIcon();
      _showIcons(icons, current);
    } on AlternateAppIconException catch (error) {
      _showStatus(error.toString());
    }
  }

  void _showIcons(List<String> icons, String? current) {
    if (!mounted) {
      return;
    }
    setState(() {
      _icons = icons;
      _current = current;
    });
  }

  Future<void> _select(String? name) async {
    try {
      await AlternateAppIcon.setIcon(name);
      await _load();
    } on AlternateAppIconException catch (error) {
      _showStatus(error.toString());
    }
  }

  Future<void> _switchLater() async {
    final String? next = _current == null ? _icons.firstOrNull : null;
    _showStatus('Switching to ${next ?? 'primary'} in 5 s');
    await Future<void>.delayed(const Duration(seconds: 5));
    await _select(next);
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final XFile? photo = await ImagePicker().pickImage(source: source);
    _showStatus(photo == null ? 'No photo picked' : 'Picked ${photo.name}');
  }

  Future<void> _showNotification() async {
    await _requestNotificationPermission();
    await _notifications.show(
      id: 1,
      title: 'alternate_app_icon',
      body: 'Tap to open the app',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'example',
          'Example',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  Future<void> _requestNotificationPermission() async {
    await _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    await _notifications
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true);
  }

  void _showStatus(String status) {
    if (!mounted) {
      return;
    }
    setState(() => _status = status);
  }
}

class _IconTile extends StatelessWidget {
  final String? name;
  final bool isCurrent;
  final ValueChanged<String?> onSelected;

  const _IconTile({
    required this.name,
    required this.isCurrent,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(name ?? 'primary'),
      trailing: isCurrent ? const Icon(Icons.check) : null,
      onTap: () => onSelected(name),
    );
  }
}
