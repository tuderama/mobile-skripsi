import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:mobile_skripsi/viewModels/notification_viewModel.dart';
import 'package:provider/provider.dart';

class NotifikasiPage extends StatefulWidget {
  const NotifikasiPage({super.key});

  @override
  State<NotifikasiPage> createState() => _NotifikasiPageState();
}

class _NotifikasiPageState extends State<NotifikasiPage> {
  @override
  void initState() {
    super.initState();
    // Panggil API saat halaman dibuka (setelah frame pertama dirender)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<NotificationViewModel>(context, listen: false).fetchNotifications();
    });
  }

  // Helper untuk format jam (ambil dari created_at string)
  String _formatTime(String dateString) {
    try {
      DateTime dateTime = DateTime.parse(dateString);
      return DateFormat('HH:mm').format(dateTime); // Contoh: 10:48
    } catch (e) {
      return "-";
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        backgroundColor: Colors.white,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, size: 30),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Image(image: AssetImage('image/logo.png'), width: 80),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Consumer<NotificationViewModel>(
          builder: (context, viewModel, child) {
            // 1. Tampilkan Loading
            if (viewModel.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            // 2. Tampilkan jika Kosong
            if (viewModel.notifications.isEmpty) {
              return Center(
                child: Text(
                  "Belum ada notifikasi",
                  style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey),
                ),
              );
            }

            // 3. Tampilkan List Data
            return Column(
              children: [
                const SizedBox(height: 20),

                Text(
                  "Notifikasi",
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 10),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    // Jumlah item = Data Notifikasi + 1 (Tombol Hapus)
                    itemCount: viewModel.notifications.length + 1,

                    separatorBuilder: (context, index) => const SizedBox(height: 10),

                    itemBuilder: (context, index) {
                      // Cek apakah ini item terakhir (untuk tombol Hapus Semua)
                      if (index == viewModel.notifications.length) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 20, top: 10),
                          child: Center(
                            child: FilledButton(
                              // PANGGIL FUNGSI DELETE ALL DISINI
                              onPressed: () {
                                // Tampilkan dialog konfirmasi (opsional tapi bagus)
                                showDialog(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: Text("Hapus Semua?"),
                                    content: Text("Notifikasi tidak bisa dikembalikan."),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(ctx),
                                        child: Text("Batal"),
                                      ),
                                      TextButton(
                                        onPressed: () {
                                          Navigator.pop(ctx);
                                          viewModel.deleteAllNotifications();
                                        },
                                        child: Text("Hapus", style: TextStyle(color: Colors.red)),
                                      ),
                                    ],
                                  ),
                                );
                              },
                              style: ButtonStyle(
                                backgroundColor: WidgetStatePropertyAll(
                                  const Color(0xFF0D4715),
                                ),
                                shape: WidgetStatePropertyAll(
                                  RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                padding: const WidgetStatePropertyAll(
                                  EdgeInsets.symmetric(vertical: 12, horizontal: 20),
                                ),
                              ),
                              child: Text(
                                "Hapus semua",
                                style: GoogleFonts.poppins(fontSize: 14),
                              ),
                            ),
                          ),
                        );
                      }

                      // Ambil data notifikasi berdasarkan index
                      final notif = viewModel.notifications[index];

                      // Tampilkan Data Asli dari API
                      return ListTile(
                        tileColor: Colors.redAccent.withOpacity(0.1),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        leading: CircleAvatar(
                          backgroundColor: Colors.red,
                          radius: 25,
                          child: const Icon(
                            Icons.warning_amber,
                            color: Colors.white,
                            size: 30,
                          ),
                        ),
                        // Gunakan title statis atau dari API jika ada field 'title'
                        title: Text(
                          "Peringatan Udara",
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.red,
                          ),
                        ),
                        // Gunakan message dari database
                        subtitle: Text(
                          notif.message,
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: Colors.black,
                          ),
                        ),
                        // Format jam dari created_at
                        trailing: Text(
                          _formatTime(notif.createdAt),
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: Colors.black,
                          ),
                        ),
                      );
                    },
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