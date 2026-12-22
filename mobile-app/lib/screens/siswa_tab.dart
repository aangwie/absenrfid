import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'siswa_form_screen.dart';

class SiswaTab extends StatefulWidget {
  const SiswaTab({super.key});

  @override
  State<SiswaTab> createState() => _SiswaTabState();
}

class _SiswaTabState extends State<SiswaTab> {
  late final AppState _state;
  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _debounce;

  List<Siswa> _items = [];
  List<Kelas> _kelasList = [];
  int _page = 1;
  int _lastPage = 1;
  int _total = 0;
  int? _kelasId;
  String _query = '';
  bool _loading = true;
  bool _loadingMore = false;
  int? _deletingId;
  String? _error;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _state = AppScope.read(context);
    _state.siswaChanged.addListener(_reload);
    _fetchKelas();
    _reload();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _state.siswaChanged.removeListener(_reload);
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchKelas() async {
    try {
      final list = await _state.api.kelas();
      if (!mounted) return;
      setState(() => _kelasList = list);
    } catch (_) {
      // Filter kelas opsional; daftar siswa tetap bisa dipakai.
    }
  }

  Future<void> _reload() async {
    final req = ++_requestId;
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final result = await _state.api.siswaList(q: _query, kelasId: _kelasId, page: 1);
      if (!mounted || req != _requestId) return;
      setState(() {
        _items = result.items;
        _page = result.currentPage;
        _lastPage = result.lastPage;
        _total = result.total;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted || req != _requestId) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || req != _requestId) return;
      setState(() {
        _error = 'Gagal memuat data siswa.';
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || _page >= _lastPage) return;
    setState(() => _loadingMore = true);
    try {
      final result = await _state.api.siswaList(q: _query, kelasId: _kelasId, page: _page + 1);
      if (!mounted) return;
      setState(() {
        _items = [..._items, ...result.items];
        _page = result.currentPage;
        _lastPage = result.lastPage;
        _total = result.total;
        _loadingMore = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 380), () {
      if (!mounted) return;
      _query = value.trim();
      _reload();
    });
  }

  void _selectKelas(int? id) {
    if (_kelasId == id) return;
    setState(() => _kelasId = id);
    _reload();
  }

  Future<void> _openForm([Siswa? siswa]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => SiswaFormScreen(siswa: siswa)),
    );
    if (saved == true && mounted) {
      _state.notifySiswaChanged();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(siswa == null ? 'Siswa berhasil ditambahkan.' : 'Data siswa berhasil diperbarui.')),
      );
    }
  }

  Future<void> _confirmDelete(Siswa siswa) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.delete_forever_rounded, color: AppColors.rose, size: 34),
        title: const Text('Hapus Siswa?'),
        content: Text(
          'Data ${siswa.nama} (NISN ${siswa.nisn}) akan dihapus permanen dari server.',
          style: const TextStyle(height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.rose,
              minimumSize: const Size(96, 44),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _deletingId = siswa.id);
    try {
      await _state.api.deleteSiswa(siswa.id);
      if (!mounted) return;
      setState(() => _deletingId = null);
      _state.notifySiswaChanged();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${siswa.nama} dihapus.')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _deletingId = null);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _deletingId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal menghapus siswa. Coba lagi.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _Header(total: _total),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: TextField(
            controller: _searchCtrl,
            onChanged: _onSearchChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Cari nama, NISN, RFID, kelas...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchCtrl.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Hapus pencarian',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _searchCtrl.clear();
                        _debounce?.cancel();
                        setState(() => _query = '');
                        _reload();
                      },
                    ),
            ),
          ),
        ),
        if (_kelasList.isNotEmpty)
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: const Text('Semua'),
                    selected: _kelasId == null,
                    showCheckmark: false,
                    selectedColor: AppColors.primary,
                    backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
                    labelStyle: TextStyle(
                      color: _kelasId == null ? Colors.white : Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                    onSelected: (_) => _selectKelas(null),
                  ),
                ),
                for (final k in _kelasList)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(k.nama),
                      selected: _kelasId == k.id,
                      showCheckmark: false,
                      selectedColor: AppColors.primary,
                      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
                      labelStyle: TextStyle(
                        color: _kelasId == k.id ? Colors.white : Theme.of(context).colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                      onSelected: (_) => _selectKelas(k.id),
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        Expanded(child: _buildContent()),
      ],
    );
  }

  Widget _buildContent() {
    if (_loading && _items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _items.isEmpty) {
      return RefreshIndicator(
        onRefresh: _reload,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 40),
            StateMessage(
              icon: Icons.cloud_off_rounded,
              title: 'Gagal memuat siswa',
              message: _error!,
              actionLabel: 'Coba Lagi',
              onAction: _reload,
              color: AppColors.rose,
            ),
          ],
        ),
      );
    }
    if (_items.isEmpty) {
      return RefreshIndicator(
        onRefresh: _reload,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 36),
            StateMessage(
              icon: _query.isNotEmpty || _kelasId != null
                  ? Icons.search_off_rounded
                  : Icons.groups_rounded,
              title: _query.isNotEmpty || _kelasId != null
                  ? 'Siswa tidak ditemukan'
                  : 'Belum ada data siswa',
              message: _query.isNotEmpty || _kelasId != null
                  ? 'Coba kata kunci lain atau ganti filter kelas.'
                  : 'Tekan tombol Tambah Siswa lalu scan kartu RFID untuk mendaftarkan siswa baru.',
              actionLabel: _query.isNotEmpty || _kelasId != null ? null : 'Tambah Siswa',
              onAction: _query.isNotEmpty || _kelasId != null ? null : () => _openForm(),
              color: AppColors.teal,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _reload,
      color: AppColors.primary,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 110),
        itemCount: _items.length + 1,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index == _items.length) return _buildFooter();
          final siswa = _items[index];
          return _SiswaCard(
            siswa: siswa,
            deleting: _deletingId == siswa.id,
            onTap: () => _openForm(siswa),
            onEdit: () => _openForm(siswa),
            onDelete: () => _confirmDelete(siswa),
          );
        },
      ),
    );
  }

  Widget _buildFooter() {
    final info = _loading
        ? 'Memuat ulang...'
        : 'Menampilkan ${_items.length} dari $_total siswa';
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        children: [
          if (_error != null) ...[
            ErrorBanner(message: _error!),
            const SizedBox(height: 10),
          ],
          Text(
            info,
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (_page < _lastPage) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _loadingMore ? null : _loadMore,
              icon: _loadingMore
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.expand_more_rounded),
              label: Text(_loadingMore ? 'Memuat...' : 'Muat Lebih Banyak'),
            ),
          ],
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final int total;

  const _Header({required this.total});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -40,
            right: -30,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.1)),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.groups_rounded, color: Colors.white, size: 25),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Data Siswa',
                          style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -0.4),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$total siswa terdaftar • ketuk kartu untuk edit',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white70, fontSize: 11.5, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SiswaCard extends StatelessWidget {
  final Siswa siswa;
  final bool deleting;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _SiswaCard({
    required this.siswa,
    required this.deleting,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final genderColor = siswa.gender == 'P' ? AppColors.pink : AppColors.deepBlue;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: deleting ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SiswaAvatar(nama: siswa.nama, fotoUrl: siswa.fotoUrl, size: 52),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            siswa.nama,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                              height: 1.2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: genderColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            siswa.gender,
                            style: TextStyle(color: genderColor, fontSize: 10.5, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        Pill(
                          label: 'NISN ${siswa.nisn}',
                          icon: Icons.badge_rounded,
                          color: AppColors.indigo,
                        ),
                        Pill(
                          label: siswa.kelasNama ?? '-',
                          icon: Icons.class_rounded,
                          color: AppColors.purpleGradient.colors.last,
                        ),
                        Pill(
                          label: 'RFID ${siswa.rfidTag}',
                          icon: Icons.nfc_rounded,
                          color: AppColors.teal,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              if (deleting)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.2),
                  ),
                )
              else
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _MiniIconButton(
                      icon: Icons.edit_rounded,
                      color: AppColors.primary,
                      tooltip: 'Edit ${siswa.nama}',
                      onTap: onEdit,
                    ),
                    const SizedBox(height: 6),
                    _MiniIconButton(
                      icon: Icons.delete_outline_rounded,
                      color: AppColors.rose,
                      tooltip: 'Hapus ${siswa.nama}',
                      onTap: onDelete,
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniIconButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback onTap;

  const _MiniIconButton({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: SizedBox(
            width: 34,
            height: 34,
            child: Icon(icon, size: 18, color: color),
          ),
        ),
      ),
    );
  }
}
