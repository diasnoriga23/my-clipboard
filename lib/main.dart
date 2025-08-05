import 'dart:io';
import 'package:clipboard/style/theme.dart';
import 'package:clipboard_watcher/clipboard_watcher.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await windowManager.ensureInitialized();

  WindowOptions windowOptions = const WindowOptions(
    size: Size(350, 450),
    center: true,
    backgroundColor: Colors.transparent,
    skipTaskbar: false,
    titleBarStyle: TitleBarStyle.hidden,
  );
  windowManager.waitUntilReadyToShow(windowOptions, () async {
    await windowManager.setSkipTaskbar(true);
    await windowManager.hide();
    await windowManager.setPreventClose(true);
    windowManager.setAlwaysOnTop(true);
    windowManager.setTitleBarStyle(TitleBarStyle.hidden,
        windowButtonVisibility: false);
    windowManager.setMovable(false); // ❌ Mencegah window bisa di-drag
    windowManager.setResizable(false); // (Opsional) Mencegah resize
  });

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp>
    with ClipboardListener, TrayListener, WindowListener {
  List<String> clipboardHistory = [];
  bool isDarkMode = false;
  bool isAbout = false;

  @override
  void initState() {
    super.initState();
    clipboardWatcher.addListener(this);
    clipboardWatcher.start(); // Mulai otomatis saat aplikasi dibuka
    enableAutoLaunch();
    _initTray(); // Inisialisasi Tray Menu

    // Aktifkan window manager
    windowManager.setPreventClose(true);

    // Tambahkan listener ke windowManager
    windowManager.addListener(this);
  }

  // Saat kehilangan fokus, sembunyikan aplikasi
  @override
  void onWindowBlur() {
    windowManager.hide();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: Scaffold(
        backgroundColor: isDarkMode ? darkBg : lightBg,
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(45),
          child: AppBar(
            backgroundColor: isDarkMode ? darkAppbar : lightAppbar,
            scrolledUnderElevation: 0,
            centerTitle: false,
            title: Text(
              'My Clipboard',
              style: primaryTxtStyle.copyWith(fontSize: 18, fontWeight: bold),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.delete_sweep_rounded),
                onPressed: () {
                  setState(() {
                    clipboardHistory.clear();
                  });
                },
                // tooltip: 'Clear all',
              ),
              MenuAnchor(
                style: MenuStyle(
                    elevation: const MaterialStatePropertyAll(1),
                    backgroundColor: MaterialStatePropertyAll(
                        isDarkMode ? darkAppbar : lightAppbar)),
                builder: (BuildContext context, MenuController controller,
                    Widget? child) {
                  return IconButton(
                    onPressed: () {
                      if (controller.isOpen) {
                        controller.close();
                      } else {
                        controller.open();
                      }
                    },
                    icon: const Icon(Icons.settings_rounded),
                    // tooltip: 'Show menu',
                  );
                },
                menuChildren: [
                  MenuItemButton(
                    onPressed: () {
                      setState(() {
                        isDarkMode = !isDarkMode;
                      });
                    },
                    child: Row(
                      children: [
                        Icon(isDarkMode
                            ? Icons.wb_sunny
                            : Icons.nightlight_round),
                        const SizedBox(
                          width: 5,
                        ),
                        Text(
                          isDarkMode ? 'Light Mode' : 'Dark Mode',
                          style: primaryTxtStyle.copyWith(fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  MenuItemButton(
                    onPressed: () {
                      setState(() {
                        if (isAbout) {
                          isAbout = false;
                        } else {
                          isAbout = true;
                        }
                      });
                    },
                    child: Row(
                      children: [
                        Icon(isAbout
                            ? Icons.arrow_back_ios_rounded
                            : Icons.info_rounded),
                        const SizedBox(
                          width: 5,
                        ),
                        Text(
                          isAbout ? 'Back' : 'About',
                          style: primaryTxtStyle.copyWith(fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  MenuItemButton(
                    onPressed: () async {
                      await windowManager.destroy();
                      exit(0);
                    },
                    child: Row(
                      children: [
                        const Icon(Icons.clear_rounded),
                        const SizedBox(
                          width: 5,
                        ),
                        Text(
                          'Quit',
                          style: primaryTxtStyle.copyWith(fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        body: isAbout
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Created by Seka\nVersiopn app 1.0.0',
                      style: primaryTxtStyle,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(
                      height: 10,
                    ),
                    ElevatedButton(
                        style: ButtonStyle(
                          elevation: const MaterialStatePropertyAll(0),
                          backgroundColor: MaterialStatePropertyAll(
                              isDarkMode ? darkAppbar : lightAppbar),
                        ),
                        onPressed: () {
                          setState(() {
                            isAbout = false;
                          });
                        },
                        child: Text(
                          'Back',
                          style: primaryTxtStyle,
                        )),
                  ],
                ),
              )
            : clipboardHistory.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.asset(
                          "assets/png/icon_x1.png",
                          color: isDarkMode ? darkImg : lightImg,
                          width: 90,
                        ),
                        Text(
                          'Clipboard Empty',
                          style: primaryTxtStyle.copyWith(
                              fontSize: 16,
                              color: isDarkMode ? darkImg : lightImg),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    itemCount: clipboardHistory.length > 15
                        ? 15
                        : clipboardHistory.length,
                    itemBuilder: (context, index) {
                      final item = clipboardHistory
                          .take(15) // Ambil 15 item terbaru
                          .toList()[index];
                      return Card(
                        elevation: 0,
                        color: isDarkMode ? darkList : lightList,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 0),
                          title: Text(
                            item,
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                            style: primaryTxtStyle.copyWith(fontSize: 14),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Tooltip(
                                  margin: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  preferBelow:
                                      false, // Tooltip muncul di atas jika ada cukup ruang
                                  triggerMode: TooltipTriggerMode
                                      .tap, // Muncul saat diklik/hover
                                  showDuration: const Duration(
                                      seconds: 0), // Durasi tooltip tampil
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                        color: isDarkMode
                                            ? darkBorder
                                            : lightBorder,
                                        width: 1),
                                    color: isDarkMode
                                        ? darkTooltip
                                        : lightTooltip, // Warna latar belakang tooltip
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  richMessage: WidgetSpan(
                                    child: LayoutBuilder(
                                        builder: (context, constraints) {
                                      final text = clipboardHistory[index];
                                      final textPainter = TextPainter(
                                        text: TextSpan(
                                          text: text,
                                          style: primaryTxtStyle.copyWith(
                                              fontSize: 12),
                                        ),
                                        maxLines: null,
                                        textDirection: TextDirection.ltr,
                                      )..layout(
                                          maxWidth: 180); // Maksimal lebar teks

                                      bool isLongText = textPainter.height >
                                          100; // Cek apakah teks panjang

                                      return SizedBox(
                                        width: 200,
                                        height: isLongText ? 100 : null,
                                        child: ScrollableTooltipContent(
                                            text: clipboardHistory[index]),
                                      );
                                    }),
                                  ),
                                  child: Icon(
                                    Icons.remove_red_eye_rounded,
                                    size: 23,
                                    color: isDarkMode ? darkImg : lightImg,
                                  )),
                              const SizedBox(
                                width: 10,
                              ),
                              InkWell(
                                splashColor: lightImg,
                                onTap: () async {
                                  await windowManager.hide();
                                  Clipboard.setData(ClipboardData(text: item));
                                },
                                child: Image.asset(
                                  "assets/png/icon_x1.png",
                                  width: 25,
                                  color: isDarkMode ? darkImg : lightImg,
                                  // width: 90,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                      // );
                    },
                  ),
      ),
    );
  }

  @override
  Future<void> onClipboardChanged() async {
    ClipboardData? newClipboardData =
        await Clipboard.getData(Clipboard.kTextPlain);
    if (newClipboardData != null &&
        newClipboardData.text != null &&
        newClipboardData.text!.isNotEmpty) {
      setState(() {
        if (!clipboardHistory.contains(newClipboardData.text!)) {
          clipboardHistory.insert(0, newClipboardData.text!);
        }
      });
    }
  }

  @override
  void dispose() {
    clipboardWatcher.removeListener(this);
    clipboardWatcher.stop();
    trayManager.removeListener(this);
    windowManager.removeListener(this);
    super.dispose();
  }

  // Inisialisasi Tray Menu (Menampilkan di AppBar macOS)
  void _initTray() async {
    trayManager.addListener(this);

    await trayManager.setIcon(
      'assets/png/icon.png',
    );
  }

  @override
  void onTrayIconMouseDown() async {
    bool visible = await windowManager.isVisible();

    if (visible) {
      await windowManager
          .hide(); // Sembunyikan window, tapi aplikasi tetap berjalan
    } else {
      await positionWindowBelowTrayIcon();
      await windowManager.show();
      await windowManager.focus();
    }

    setState(() {}); // Perbarui UI
  }

  Future<void> positionWindowBelowTrayIcon() async {
    // Dapatkan posisi ikon tray
    Rect? trayBounds = await trayManager.getBounds();
    if (trayBounds == null) return;

    // Ukuran window aplikasi
    Size windowSize = await windowManager.getSize();

    // Posisi X: Tengah ikon tray
    double x =
        trayBounds.left + (trayBounds.width / 2) - (windowSize.width / 2);

    // Posisi Y: Tepat di bawah menu bar
    double y = trayBounds.top + trayBounds.height + 5; // Tambah margin 5px

    // Atur posisi window
    await windowManager.setPosition(Offset(x, y));
  }

  @override
  void onTrayMenuItemClick(MenuItem menuItem) async {
    if (menuItem.label == "Show App") {
      await windowManager.show();
    } else if (menuItem.label == "Quit") {
      await windowManager.destroy();
      exit(0);
    }
  }

  // Menjadikan aplikasi berjalan otomatis saat Mac dinyalakan
  void enableAutoLaunch() async {
    if (Platform.isMacOS) {
      Process.run('osascript', [
        '-e',
        'tell application "System Events" to make login item at end with properties {name: "Clipboard History", path: "/Applications/ClipboardHistory.app", hidden: false}'
      ]);
    }
  }
}

class ScrollableTooltipContent extends StatefulWidget {
  final String text;

  const ScrollableTooltipContent({Key? key, required this.text})
      : super(key: key);

  @override
  // ignore: library_private_types_in_public_api
  _ScrollableTooltipContentState createState() =>
      _ScrollableTooltipContentState();
}

class _ScrollableTooltipContentState extends State<ScrollableTooltipContent> {
  late ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Scrollbar(
        thumbVisibility: true,
        controller: _scrollController,
        child: SingleChildScrollView(
          controller: _scrollController,
          child: Text(
            widget.text,
            style: primaryTxtStyle.copyWith(fontSize: 12),
          ),
        ),
      ),
    );
  }
}
