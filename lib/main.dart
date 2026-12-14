import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'models/produk_model.dart';
import 'services/auth_service.dart';
import 'widgets/login_dialog.dart';
import 'widgets/order_detail_dialog.dart';

void main() {
  runApp(const SoleVaultApp());
}

class SoleVaultApp extends StatelessWidget {
  const SoleVaultApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SoleVault',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: kGold,
      ),
      home: const LandingPage(),
    );
  }
}

class PromoSlide {
  final String badge;
  final String judul;
  final String subjudul;
  final String imageUrl;

  const PromoSlide({
    required this.badge,
    required this.judul,
    required this.subjudul,
    required this.imageUrl,
  });
}

class LandingPage extends StatefulWidget {
  const LandingPage({super.key});

  @override
  State<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends State<LandingPage> {
  final ScrollController _scrollController = ScrollController();
  final PageController _carouselController = PageController();

  final GlobalKey _berandaKey = GlobalKey();
  final GlobalKey _aboutKey = GlobalKey();
  final GlobalKey _contactKey = GlobalKey();

  int _currentSlide = 0;
  String _activeNav = 'Beranda';
  AuthUser? _user;
  bool _loggingOut = false;

  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _kontakController = TextEditingController();
  final TextEditingController _pesanController = TextEditingController();

  final List<PromoSlide> _promos = const [
    PromoSlide(
      badge: 'MEGA SALE 50%',
      judul: 'Koleksi Sneakers Akhir Tahun',
      subjudul: 'Diskon hingga 50% untuk seri lari dan kasual.',
      imageUrl:
          'https://images.unsplash.com/photo-1542291026-7eec264c27ff?auto=format&fit=crop&w=1200&q=80',
    ),
    PromoSlide(
      badge: 'VOUCHER EKSKLUSIF',
      judul: 'Gratis Ongkir Seluruh Indonesia',
      subjudul: 'Min. belanja Rp 300.000 pakai kode: SOLEFREE',
      imageUrl:
          'https://images.unsplash.com/photo-1556906781-9a412961c28c?auto=format&fit=crop&w=1200&q=80',
    ),
    PromoSlide(
      badge: 'NEW ARRIVAL',
      judul: 'Edisi Terbatas Streetwear 2026',
      subjudul: 'Stok terbatas! Amankan ukuranmu sekarang.',
      imageUrl:
          'https://images.unsplash.com/photo-1600185365483-26d7a4cc7519?auto=format&fit=crop&w=1200&q=80',
    ),
  ];

  final List<ProdukModel> _produks = const [
    ProdukModel(
      nama: 'AeroRun Crimson',
      deskripsi: 'Sepatu lari ringan dengan bantalan responsif harian.',
      harga: 'Rp 595.000',
      hargaCoret: 'Rp 850.000',
      badge: '-30%',
      badgeColor: Colors.red,
      imageUrl:
          'https://images.unsplash.com/photo-1542291026-7eec264c27ff?auto=format&fit=crop&w=600&q=80',
    ),
    ProdukModel(
      nama: 'Urban Classic Low',
      deskripsi: 'Desain kanvas klasik untuk gaya kasual dan kampus.',
      harga: 'Rp 420.000',
      badge: 'Best Seller',
      badgeColor: kGold,
      imageUrl:
          'https://images.unsplash.com/photo-1525966222134-fcfa99b8ae77?auto=format&fit=crop&w=600&q=80',
    ),
    ProdukModel(
      nama: 'Volt Neon Runner',
      deskripsi: 'Sol anti-slip dengan sirkulasi udara maksimal.',
      harga: 'Rp 675.000',
      hargaCoret: 'Rp 900.000',
      badge: 'Promo',
      badgeColor: Colors.green,
      imageUrl:
          'https://images.unsplash.com/photo-1606107557195-0e29a4b5b4aa?auto=format&fit=crop&w=600&q=80',
    ),
    ProdukModel(
      nama: 'CloudWhite High',
      deskripsi: 'Kulit sintetis premium yang tahan lama dan mudah dibersihkan.',
      harga: 'Rp 750.000',
      badge: 'Baru',
      badgeColor: Colors.blue,
      imageUrl:
          'https://images.unsplash.com/photo-1595950653106-6c9ebd614d3a?auto=format&fit=crop&w=600&q=80',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _muatSesi();
  }

  Future<void> _muatSesi() async {
    final user = await AuthService.currentUser();
    if (!mounted || user == null) return;
    setState(() => _user = user);
  }

  Future<void> _bukaLogin() async {
    final user = await showDialog<AuthUser>(
      context: context,
      barrierDismissible: true,
      builder: (_) => const LoginDialog(),
    );
    if (user == null || !mounted) return;
    setState(() => _user = user);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Selamat datang, ${user.username}!'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _keluar() async {
    if (_loggingOut) return;
    setState(() => _loggingOut = true);
    await AuthService.logout();
    if (!mounted) return;
    setState(() {
      _user = null;
      _loggingOut = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Anda telah keluar dari akun SoleVault.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _scrollToSection(GlobalKey key, String label) {
    setState(() => _activeNav = label);
    final ctx = key.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _pesanProduk(ProdukModel produk) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => OrderDetailDialog(produk: produk, user: _user),
    );
  }

  void _kirimPesan() {
    if (_namaController.text.trim().isEmpty ||
        _kontakController.text.trim().isEmpty ||
        _pesanController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lengkapi semua kolom kontak dulu.')),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Pesan terkirim! Tim SoleVault akan menghubungi Anda.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
    _namaController.clear();
    _kontakController.clear();
    _pesanController.clear();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _carouselController.dispose();
    _namaController.dispose();
    _kontakController.dispose();
    _pesanController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double width = MediaQuery.of(context).size.width;
    final bool isMobile = width < 600;
    final int crossAxisCount = width >= 1000 ? 4 : (width >= 600 ? 2 : 1);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A1D20),
        foregroundColor: Colors.white,
        elevation: 2,
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.bolt, color: kGold),
            SizedBox(width: 6),
            Text(
              'SOLEVAULT',
              style: TextStyle(
                color: kGold,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ),
        actions: isMobile
            ? null
            : [
                _navButton('Beranda', _berandaKey),
                _navButton('About', _aboutKey),
                _navButton('Contact', _contactKey),
                const SizedBox(width: 12),
                _user == null ? _tombolMasuk() : _infoUser(),
                const SizedBox(width: 16),
              ],
      ),
      drawer: isMobile
          ? Drawer(
              child: ListView(
                children: [
                  const DrawerHeader(
                    decoration: BoxDecoration(color: Color(0xFF1A1D20)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Icon(Icons.bolt, color: kGold, size: 32),
                        SizedBox(height: 8),
                        Text(
                          'SOLEVAULT',
                          style: TextStyle(
                            color: kGold,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.home),
                    title: const Text('Beranda'),
                    selected: _activeNav == 'Beranda',
                    onTap: () {
                      Navigator.pop(context);
                      _scrollToSection(_berandaKey, 'Beranda');
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.info_outline),
                    title: const Text('About'),
                    selected: _activeNav == 'About',
                    onTap: () {
                      Navigator.pop(context);
                      _scrollToSection(_aboutKey, 'About');
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.contact_mail_outlined),
                    title: const Text('Contact'),
                    selected: _activeNav == 'Contact',
                    onTap: () {
                      Navigator.pop(context);
                      _scrollToSection(_contactKey, 'Contact');
                    },
                  ),
                  const Divider(),
                  if (_user == null)
                    ListTile(
                      leading: const Icon(Icons.login),
                      title: const Text('Masuk'),
                      onTap: () {
                        Navigator.pop(context);
                        _bukaLogin();
                      },
                    )
                  else ...[
                    ListTile(
                      leading: CircleAvatar(
                        backgroundColor: kGold,
                        child: Text(
                          _user!.username.isNotEmpty
                              ? _user!.username[0].toUpperCase()
                              : 'U',
                          style: const TextStyle(
                            color: kDark,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text(_user!.username),
                      subtitle: Text(_user!.email),
                    ),
                    ListTile(
                      leading: const Icon(Icons.logout),
                      title: const Text('Keluar'),
                      onTap: () {
                        Navigator.pop(context);
                        _keluar();
                      },
                    ),
                  ],
                ],
              ),
            )
          : null,
      body: SingleChildScrollView(
        controller: _scrollController,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. BERANDA + CAROUSEL PROMO
            Container(
              key: _berandaKey,
              height: isMobile ? 250 : 400,
              color: Colors.black,
              child: Stack(
                children: [
                  PageView.builder(
                    controller: _carouselController,
                    itemCount: _promos.length,
                    onPageChanged: (index) {
                      setState(() => _currentSlide = index);
                    },
                    itemBuilder: (context, index) {
                      final item = _promos[index];
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.network(
                            item.imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => Container(
                              color: Colors.grey[850],
                              alignment: Alignment.center,
                              child: const Icon(Icons.image_not_supported,
                                  color: Colors.white54, size: 48),
                            ),
                          ),
                          Container(
                            color: Colors.black.withValues(alpha: 0.5),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: kGold,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    item.badge,
                                    style: const TextStyle(
                                      color: Colors.black,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  item.judul,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: isMobile ? 20 : 30,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  item.subjudul,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: isMobile ? 13 : 15,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  Positioned(
                    left: 8,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: IconButton(
                        icon: const Icon(Icons.chevron_left,
                            color: Colors.white, size: 32),
                        onPressed: () {
                          final prev =
                              (_currentSlide - 1 + _promos.length) % _promos.length;
                          _carouselController.animateToPage(
                            prev,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                          );
                        },
                      ),
                    ),
                  ),
                  Positioned(
                    right: 8,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: IconButton(
                        icon: const Icon(Icons.chevron_right,
                            color: Colors.white, size: 32),
                        onPressed: () {
                          final next = (_currentSlide + 1) % _promos.length;
                          _carouselController.animateToPage(
                            next,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                          );
                        },
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 12,
                    left: 0,
                    right: 0,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(_promos.length, (index) {
                        final active = index == _currentSlide;
                        return Container(
                          width: active ? 20 : 8,
                          height: 8,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                            color: active ? kGold : Colors.white54,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              ),
            ),

            // 2. KATALOG CARD
            Padding(
              padding: EdgeInsets.all(isMobile ? 16 : 32),
              child: Column(
                children: [
                  const Text(
                    'Katalog Unggulan',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Pilihan sepatu terbaik dengan penawaran spesial',
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 20),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _produks.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: isMobile ? 1.05 : 0.78,
                    ),
                    itemBuilder: (context, index) {
                      final p = _produks[index];
                      return Card(
                        elevation: 2,
                        clipBehavior: Clip.antiAlias,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.network(
                                    p.imageUrl,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) => Container(
                                      color: Colors.grey[200],
                                      child: const Icon(Icons.shopping_bag),
                                    ),
                                  ),
                                  Positioned(
                                    top: 8,
                                    left: 8,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: p.badgeColor,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        p.badge,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    p.nama,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    p.deskripsi,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.grey,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  if (p.hargaCoret != null)
                                    Text(
                                      p.hargaCoret!,
                                      style: const TextStyle(
                                        decoration: TextDecoration.lineThrough,
                                        color: Colors.grey,
                                        fontSize: 12,
                                      ),
                                    ),
                                  Text(
                                    p.harga,
                                    style: const TextStyle(
                                      color: Colors.indigo,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF1A1D20),
                                        foregroundColor: Colors.white,
                                      ),
                                      onPressed: () => _pesanProduk(p),
                                      child: const Text('Pesan Sekarang'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            // 3. ABOUT
            Container(
              key: _aboutKey,
              color: Colors.white,
              padding: EdgeInsets.all(isMobile ? 20 : 40),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'TENTANG KAMI',
                        style: TextStyle(
                          color: kGold,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Melangkah Lebih Nyaman Bersama SoleVault',
                        style: TextStyle(
                            fontSize: 22, fontWeight: FontWeight.bold),
                      ),
                      SizedBox(height: 12),
                      Text(
                        'SoleVault menghadirkan koleksi sneakers, sepatu lari, dan sepatu kasual pilihan dengan kualitas terjamin untuk kebutuhan harian hingga aktivitas olahraga.',
                        style: TextStyle(color: Colors.black87, height: 1.5),
                      ),
                      SizedBox(height: 12),
                      Text('• 100% Produk Original & Bergaransi'),
                      Text('• Garansi Tukar Ukuran hingga 7 Hari'),
                      Text('• Pengiriman Cepat ke Seluruh Indonesia'),
                    ],
                  ),
                ),
              ),
            ),

            // 4. CONTACT
            Container(
              key: _contactKey,
              padding: EdgeInsets.all(isMobile ? 20 : 40),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 550),
                  child: Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          const Text(
                            'Hubungi Kami',
                            style: TextStyle(
                                fontSize: 20, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _namaController,
                            decoration: const InputDecoration(
                              labelText: 'Nama Lengkap',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _kontakController,
                            decoration: const InputDecoration(
                              labelText: 'Email / No. WhatsApp',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _pesanController,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              labelText: 'Pesan',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: kGold,
                                foregroundColor: Colors.black,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                              ),
                              onPressed: _kirimPesan,
                              icon: const Icon(Icons.send),
                              label: const Text(
                                'Kirim Pesan',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // FOOTER
            Container(
              color: const Color(0xFF1A1D20),
              padding: const EdgeInsets.all(16),
              child: const Text(
                '© 2026 SoleVault. All Rights Reserved.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tombolMasuk() {
    return FilledButton.icon(
      onPressed: _bukaLogin,
      style: FilledButton.styleFrom(
        backgroundColor: kGold,
        foregroundColor: kDark,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      icon: const Icon(Icons.login, size: 18),
      label: const Text(
        'Masuk',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _infoUser() {
    final user = _user!;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          radius: 15,
          backgroundColor: kGold,
          child: Text(
            user.username.isNotEmpty ? user.username[0].toUpperCase() : 'U',
            style: const TextStyle(
              color: kDark,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          user.username,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        TextButton(
          onPressed: _loggingOut ? null : _keluar,
          child: const Text('Keluar', style: TextStyle(color: kGold)),
        ),
      ],
    );
  }

  Widget _navButton(String label, GlobalKey key) {
    final bool isSelected = _activeNav == label;
    return TextButton(
      onPressed: () => _scrollToSection(key, label),
      child: Text(
        label,
        style: TextStyle(
          color: isSelected ? kGold : Colors.white,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
  }
}