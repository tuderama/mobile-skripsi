import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_skripsi/models/home_model.dart';
import 'package:mobile_skripsi/service/mqtt_service.dart';
import 'package:mobile_skripsi/viewModels/home_viewModel.dart';
import 'package:mobile_skripsi/viewModels/notification_viewModel.dart';
import 'package:mobile_skripsi/viewModels/profile_viewModel.dart';
import 'package:mobile_skripsi/views/notifikasi_page.dart';
import 'package:mobile_skripsi/views/profile_page.dart';
import 'package:mobile_skripsi/widgets/HarianChart.dart';
import 'package:mobile_skripsi/widgets/realtimeChart.dart';
import 'package:provider/provider.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void initState() {
    super.initState();
    MqttService().connect();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HomeViewModel>().loadDevices();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Color(0xFF323232),
        elevation: 0,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Consumer<HomeViewModel>(
                builder: (context, vm, _) {
                  return PopupMenuButton<DeviceModel>(
                    onSelected: (DeviceModel selected) {
                      vm.selectDevice(selected);
                    },
                    enabled: vm.devices.isNotEmpty && !vm.isLoading,
                    offset: const Offset(0, 50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    itemBuilder: (context) => vm.devices.map((device) {
                      return PopupMenuItem<DeviceModel>(
                        value: device,
                        child: Text(device.id, style: GoogleFonts.poppins(fontSize: 14)),
                      );
                    }).toList(),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(15, 8, 10, 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0D4715),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (vm.isLoading)
                            const SizedBox(
                              height: 16, width: 16,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          else
                            Flexible(
                              child: Text(
                                vm.selectedDevice?.id ?? 'Memuat...',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(fontSize: 16, color: Colors.white),
                              ),
                            ),
                          const SizedBox(width: 5),
                          const Icon(Icons.keyboard_arrow_down, color: Colors.white),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Image(image: AssetImage('image/logo.png'), width: 80),
            Row(
              children: [
                Consumer<NotificationViewModel>(
                  builder: (context, viewModel, child) {
                    return IconButton(
                      onPressed: () {
                        viewModel.markAsRead();

                        // 2. Navigasi
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const NotifikasiPage(),
                          ),
                        );
                      },
                      // FITUR BADGE
                      icon: Badge(
                        isLabelVisible: viewModel.hasUnreadNotification,
                        backgroundColor: Colors.red,
                        smallSize: 10,
                        child: const Icon(Icons.notifications_none_outlined),
                      ),
                      color: Colors.white,
                      style: const ButtonStyle(
                        backgroundColor: WidgetStatePropertyAll(Color(0xFF0D4715)),
                      ),
                    );
                  },
                ),
                SizedBox(width: 2),
                IconButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ChangeNotifierProvider(
                          create: (_) => ProfileViewModel()..fetchProfile(),
                          child: const ProfilePage(),
                        ),
                      ),
                    );
                  },
                  icon: Icon(Icons.person),
                  color: Colors.white,
                  style: ButtonStyle(
                    backgroundColor: WidgetStatePropertyAll(Color(0xFF0D4715)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
        body: DefaultTabController(
          length: 2,
          child: Container(
            color: const Color(0xFF323232),
            child: NestedScrollView(
              headerSliverBuilder: (context, innerBoxIsScrolled) {
                return [
                  // Bagian Header (Data Realtime & Ringkasan)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 30, bottom: 20),
                      child: Column(
                        children: [
                          Consumer<HomeViewModel>(
                            builder: (context, vm, _) {
                              return StreamBuilder<AirDataWithRecommendation>(
                                key: ValueKey(vm.selectedDevice?.id),
                                stream: MqttService().airDataStream.where((data) {
                                  if (vm.selectedDevice == null) return false;
                                  return data.airData.deviceId == vm.selectedDevice!.id; // fix
                                }),
                                builder: (context, snapshot) {
                                  final coValue = snapshot.data?.airData.co ?? 0;   // fix
                                  final pmValue = snapshot.data?.airData.pm25 ?? 0; // fix
                                  final iaqiValue = snapshot.data?.airData.iaqiFinal ?? 0;
                                  final iaqiLabel = snapshot.data?.airData.iaqiLabel ?? '-';

                                  // Warna berdasarkan IAQI label
                                  Color iaqiColor() {
                                    switch (iaqiLabel) {
                                      case 'Good':             return const Color(0xFFB1F04E);
                                      case 'Moderate':         return Colors.yellowAccent;
                                      case 'Polluted':         return Colors.orangeAccent;
                                      case 'Very Polluted':    return Colors.redAccent;
                                      case 'Severely Polluted':return Colors.purple;
                                      default:                 return Colors.white;
                                    }
                                  }

                                  String iaqiLabelId() {
                                    switch (iaqiLabel) {
                                      case 'Good':              return 'Baik';
                                      case 'Moderate':          return 'Sedang';
                                      case 'Polluted':          return 'Tercemar';
                                      case 'Very Polluted':     return 'Sangat Tercemar';
                                      case 'Severely Polluted': return 'Berbahaya';
                                      default:                  return '-';
                                    }
                                  }

                                  return Column(
                                    children: [
                                      Text(
                                        iaqiLabelId(),
                                        style: GoogleFonts.poppins(
                                          fontSize: 48,
                                          color: iaqiColor(),
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      const SizedBox(height: 30),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                                        children: [
                                          // CO
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                "CO",
                                                style: GoogleFonts.poppins(fontSize: 24, color: Colors.white),
                                              ),
                                              Row(
                                                children: [
                                                  Text(
                                                    coValue.toStringAsFixed(2),
                                                    style: GoogleFonts.poppins(
                                                      fontSize: 36,
                                                      color: Colors.white,
                                                      fontWeight: FontWeight.w500,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 5),
                                                  Text(
                                                    'ppm',
                                                    style: GoogleFonts.poppins(fontSize: 14, color: Colors.white),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),

                                          // PM 2.5
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                "PM 2.5",
                                                style: GoogleFonts.poppins(fontSize: 24, color: Colors.white),
                                              ),
                                              Row(
                                                children: [
                                                  Text(
                                                    pmValue.toStringAsFixed(2),
                                                    style: GoogleFonts.poppins(
                                                      fontSize: 36,
                                                      color: Colors.white,
                                                      fontWeight: FontWeight.w500,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 5),
                                                  Text(
                                                    'µg/m³',
                                                    style: GoogleFonts.poppins(fontSize: 14, color: Colors.white),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 30),

                                      // Index IAQI
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Column(
                                            children: [
                                              Text(
                                                "Index",
                                                style: GoogleFonts.poppins(fontSize: 24, color: Colors.white),
                                              ),
                                              Row(
                                                children: [
                                                  Container(
                                                    height: 25,
                                                    width: 25,
                                                    decoration: BoxDecoration(
                                                      color: iaqiColor(),
                                                      shape: BoxShape.circle,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 5),
                                                  Text(
                                                    iaqiValue.toString(),
                                                    style: GoogleFonts.poppins(
                                                      fontSize: 36,
                                                      color: Colors.white,
                                                      fontWeight: FontWeight.w500,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 5),

                                                ],
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 20),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    "Ringkasan Realtime",
                                                    style: GoogleFonts.poppins(
                                                      fontSize: 20,
                                                      fontWeight: FontWeight.w600,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 5),
                                                  Text(
                                                    snapshot.data?.recommendation?.ringkasan ?? 'Kualitas udara dalam ruangan dalam kondisi baik.',
                                                    style: GoogleFonts.poppins(
                                                      fontSize: 14,
                                                      color: Colors.white,
                                                    ),
                                                    textAlign: TextAlign.justify,
                                                  ),
                                                  const SizedBox(height: 20),
                                                  Text(
                                                    "Saran Realtime",
                                                    style: GoogleFonts.poppins(
                                                      fontSize: 20,
                                                      fontWeight: FontWeight.w600,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 5),

                                                  // Jika recommendation null (kondisi Good), tampilkan teks default
                                                  if (snapshot.data?.recommendation == null)
                                                    Text(
                                                      'Tidak ada saran khusus, kondisi udara aman.',
                                                      style: GoogleFonts.poppins(
                                                        fontSize: 14,
                                                        color: Colors.white,
                                                      ),
                                                      textAlign: TextAlign.justify,
                                                    ),

                                                  // Jika ada recommendation, tampilkan saran sebagai list
                                                  if (snapshot.data?.recommendation != null)
                                                    ...?snapshot.data?.recommendation?.saran.asMap().entries.map(
                                                          (entry) => Padding(
                                                        padding: const EdgeInsets.only(bottom: 6),
                                                        child: Row(
                                                          crossAxisAlignment: CrossAxisAlignment.start,
                                                          children: [
                                                            Text(
                                                              '${entry.key + 1}. ',
                                                              style: GoogleFonts.poppins(
                                                                fontSize: 14,
                                                                color: Colors.white,
                                                                fontWeight: FontWeight.w600,
                                                              ),
                                                            ),
                                                            Expanded(
                                                              child: Text(
                                                                entry.value,
                                                                style: GoogleFonts.poppins(
                                                                  fontSize: 14,
                                                                  color: Colors.white,
                                                                ),
                                                                textAlign: TextAlign.justify,
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  );
                                },
                              );
                            },
                          ),

                        ],
                      ),
                    ),
                  ),

                  // Bagian TabBar (Sticky)
                  SliverAppBar(
                    pinned: true, // Membuat TabBar menempel di atas saat di-scroll
                    backgroundColor: Colors.white,
                    toolbarHeight: 0, // Menghilangkan tinggi AppBar default agar hanya menyisakan TabBar
                    elevation: 0,
                    bottom: TabBar(
                      indicatorWeight: 5,
                      indicatorColor: const Color(0xFF0D4715),
                      labelColor: Colors.black,
                      dividerColor: Colors.grey.shade400,
                      unselectedLabelColor: Colors.black,
                      tabs: [
                        Tab(
                          child: Text(
                            "CO",
                            style: GoogleFonts.poppins(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Tab(
                          child: Text(
                            "PM 2.5",
                            style: GoogleFonts.poppins(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ];
              },

              // Bagian Body (Isi dari masing-masing Tab)
              body: Container(
                color: Colors.white,
                child: TabBarView(
                  children: [
                    // Konten Tab 1 (CO)
                    SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Carbon Monoxide",
                            style: GoogleFonts.poppins(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 15),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.grey.shade400),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  "Grafik Realtime CO",
                                  style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Consumer<HomeViewModel>(
                                  builder: (context, vm, _) {
                                    if (vm.selectedDevice == null) {
                                      return const Text("Pilih device terlebih dahulu");
                                    }
                                    return RealtimeChart(
                                      key: ValueKey('co-${vm.selectedDevice!.id}'),
                                      type: AirType2.co,
                                      deviceId: vm.selectedDevice!.id,
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.grey.shade400),
                            ),
                            child: Consumer<HomeViewModel>(
                              key: const ValueKey('co-summary'),
                              builder: (context, vm, _) {
                                final co = vm.coSummary;

                                if (vm.isLoadingCO) {
                                  return const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 20),
                                    child: Center(child: CircularProgressIndicator()),
                                  );
                                }

                                if (co == null) {
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 20),
                                    child: Center(
                                      child: Text(
                                        'Data CO belum tersedia',
                                        style: GoogleFonts.poppins(fontSize: 14),
                                      ),
                                    ),
                                  );
                                }

                                return Column(
                                  children: [
                                    Text(
                                      "Grafik Harian CO",
                                      style: GoogleFonts.poppins(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 15),
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: PopupMenuButton<int>(
                                        offset: const Offset(0, 45),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        onSelected: (int value) {
                                          vm.changeDuration(value);
                                        },
                                        itemBuilder: (context) => [1, 2, 3, 5, 7].map((int day) {
                                          return PopupMenuItem<int>(
                                            value: day,
                                            child: Text(
                                              '$day Hari',
                                              style: GoogleFonts.poppins(fontSize: 14),
                                            ),
                                          );
                                        }).toList(),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(10),
                                            border: Border.all(color: Colors.grey.shade400),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  '${vm.selectedDuration} Hari',
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: GoogleFonts.poppins(
                                                    fontSize: 14,
                                                    color: Colors.black,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 5),
                                              const Icon(Icons.keyboard_arrow_down, color: Colors.black, size: 20),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    HarianChart(
                                      spots: vm.coSpots,
                                      days: vm.coParameterDays,
                                      type: AirType.co,
                                    ),
                                    const SizedBox(height: 10),
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        "Ringkasan",
                                        style: GoogleFonts.poppins(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      co.ringkasan,
                                      style: GoogleFonts.poppins(fontSize: 14),
                                      textAlign: TextAlign.justify,
                                    ),
                                    const SizedBox(height: 20),
                                    Column(
                                      children: [
                                        Text("CO Min", style: GoogleFonts.poppins(fontSize: 24)),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              co.min.toString(),
                                              style: GoogleFonts.poppins(
                                                fontSize: 48,
                                                color: Colors.blueAccent,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            const SizedBox(width: 5),
                                            Text('ppm', style: GoogleFonts.poppins(fontSize: 18)),
                                          ],
                                        ),
                                      ],
                                    ),
                                    Column(
                                      children: [
                                        Text("CO Max", style: GoogleFonts.poppins(fontSize: 24)),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              co.max.toString(),
                                              style: GoogleFonts.poppins(
                                                fontSize: 48,
                                                color: Colors.orange,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            const SizedBox(width: 5),
                                            Text('ppm', style: GoogleFonts.poppins(fontSize: 18)),
                                          ],
                                        ),
                                      ],
                                    ),
                                    Column(
                                      children: [
                                        Text("CO Avg", style: GoogleFonts.poppins(fontSize: 24)),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              co.avg.toString(),
                                              style: GoogleFonts.poppins(
                                                fontSize: 48,
                                                color: Colors.purpleAccent,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            const SizedBox(width: 5),
                                            Text('ppm', style: GoogleFonts.poppins(fontSize: 18)),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Konten Tab 2 (PM 2.5)
                    SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Particulate Matter 2.5",
                            style: GoogleFonts.poppins(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 15),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.grey.shade400),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  "Grafik Realtime PM 2.5",
                                  style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Consumer<HomeViewModel>(
                                  builder: (context, vm, _) {
                                    if (vm.selectedDevice == null) {
                                      return const Text("Pilih device terlebih dahulu");
                                    }
                                    return RealtimeChart(
                                      key: ValueKey('pm-${vm.selectedDevice!.id}'),
                                      type: AirType2.pm25,
                                      deviceId: vm.selectedDevice!.id,
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.grey.shade400),
                            ),
                            child: Consumer<HomeViewModel>(
                              key: const ValueKey('pm25-summary'),
                              builder: (context, vm, _) {
                                final pm = vm.pm25Summary;

                                if (vm.isLoadingPM25) {
                                  return const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 20),
                                    child: Center(child: CircularProgressIndicator()),
                                  );
                                }

                                if (pm == null) {
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 20),
                                    child: Center(
                                      child: Text(
                                        'Data PM 2.5 belum tersedia',
                                        style: GoogleFonts.poppins(fontSize: 14),
                                      ),
                                    ),
                                  );
                                }

                                return Column(
                                  children: [
                                    Text(
                                      "Grafik Harian PM 2.5",
                                      style: GoogleFonts.poppins(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 15),
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: PopupMenuButton<int>(
                                        offset: const Offset(0, 45),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        onSelected: (int value) {
                                          vm.changeDuration(value);
                                        },
                                        itemBuilder: (context) => [1, 2, 3, 5, 7].map((int day) {
                                          return PopupMenuItem<int>(
                                            value: day,
                                            child: Text(
                                              '$day Hari',
                                              style: GoogleFonts.poppins(fontSize: 14),
                                            ),
                                          );
                                        }).toList(),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(10),
                                            border: Border.all(color: Colors.grey.shade400),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  '${vm.selectedDuration} Hari',
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: GoogleFonts.poppins(
                                                    fontSize: 14,
                                                    color: Colors.black,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 5),
                                              const Icon(Icons.keyboard_arrow_down, color: Colors.black, size: 20),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    HarianChart(
                                      spots: vm.pm25Spots,
                                      days: vm.pm25ParameterDays,
                                      type: AirType.pm25,
                                    ),
                                    const SizedBox(height: 10),
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        "Ringkasan",
                                        style: GoogleFonts.poppins(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      pm.ringkasan,
                                      style: GoogleFonts.poppins(fontSize: 14),
                                      textAlign: TextAlign.justify,
                                    ),
                                    const SizedBox(height: 20),
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        "Rekomendasi",
                                        style: GoogleFonts.poppins(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      pm.rekomendasi,
                                      style: GoogleFonts.poppins(fontSize: 14),
                                      textAlign: TextAlign.justify,
                                    ),
                                    const SizedBox(height: 20),
                                    Column(
                                      children: [
                                        Text("PM 2.5 Min", style: GoogleFonts.poppins(fontSize: 24)),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              pm.min.toString(),
                                              style: GoogleFonts.poppins(
                                                fontSize: 48,
                                                color: Colors.blueAccent,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            const SizedBox(width: 5),
                                            Text('µg/m³', style: GoogleFonts.poppins(fontSize: 18)),
                                          ],
                                        ),
                                      ],
                                    ),
                                    Column(
                                      children: [
                                        Text("PM 2.5 Max", style: GoogleFonts.poppins(fontSize: 24)),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              pm.max.toString(),
                                              style: GoogleFonts.poppins(
                                                fontSize: 48,
                                                color: Colors.orange,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            const SizedBox(width: 5),
                                            Text('µg/m³', style: GoogleFonts.poppins(fontSize: 18)),
                                          ],
                                        ),
                                      ],
                                    ),
                                    Column(
                                      children: [
                                        Text("PM 2.5 Avg", style: GoogleFonts.poppins(fontSize: 24)),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              pm.avg.toString(),
                                              style: GoogleFonts.poppins(
                                                fontSize: 48,
                                                color: Colors.purpleAccent,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            const SizedBox(width: 5),
                                            Text('µg/m³', style: GoogleFonts.poppins(fontSize: 18)),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        )
    );
  }
}
