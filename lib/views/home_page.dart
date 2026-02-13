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
    final vm = context.read<HomeViewModel>();
    MqttService().connect();
    Future.microtask(() {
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

                    enabled: vm.devices.isNotEmpty,

                    offset: const Offset(0, 50),

                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),

                    itemBuilder: (context) {
                      return vm.devices.map((device) {
                        return PopupMenuItem<DeviceModel>(
                          value: device,
                          child: Text(
                            device.id,
                            style: GoogleFonts.poppins(fontSize: 14),
                          ),
                        );
                      }).toList();
                    },

                    child: Container(
                      padding: const EdgeInsets.fromLTRB(15, 8, 10, 8),
                      decoration: BoxDecoration(
                        color: Color(0xFF0D4715),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              vm.selectedDevice?.id ?? 'Device',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          const Icon(
                            Icons.keyboard_arrow_down,
                            color: Colors.white,
                          ),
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
          padding: EdgeInsets.symmetric(vertical: 30),
          color: Color(0xFF323232),
          child: Column(
            children: [
              Consumer<HomeViewModel>(
                builder: (context, vm, _) {
                  return StreamBuilder<AirData>(
                    key: ValueKey(vm.selectedDevice?.id),
                    stream: MqttService().airDataStream.where((data) {
                      if (vm.selectedDevice == null) return false;

                      return data.deviceId == vm.selectedDevice!.id;
                    }),
                    builder: (context, snapshot) {
                      final coValue = snapshot.data?.co ?? 0;
                      final pmValue = snapshot.data?.pm25 ?? 0;
                      Map<String, dynamic> getStatus(
                        double val,
                        double limitSedang,
                        double limitBuruk,
                      ) {
                        if (val > limitBuruk) {
                          return {
                            'level': 2,
                            'text': 'Buruk',
                            'color': Colors.redAccent,
                          };
                        } else if (val > limitSedang) {
                          return {
                            'level': 1,
                            'text': 'Sedang',
                            'color': Colors.orangeAccent,
                          };
                        } else {
                          return {
                            'level': 0,
                            'text': 'Bagus',
                            'color': const Color(0xFFB1F04E),
                          };
                        }
                      }

                      final coStatus = getStatus(coValue, 5.0, 9.0);

                      final pmStatus = getStatus(pmValue, 15.0, 25.0);

                      String mainText;
                      Color mainColor;

                      int maxLevel = (coStatus['level'] > pmStatus['level'])
                          ? coStatus['level']
                          : pmStatus['level'];

                      if (maxLevel == 2) {
                        mainText = "Buruk";
                        mainColor = Colors.redAccent;
                      } else if (maxLevel == 1) {
                        mainText = "Sedang";
                        mainColor = Colors.orangeAccent;
                      } else {
                        mainText = "Bagus";
                        mainColor = const Color(0xFFB1F04E);
                      }
                      return Column(
                        children: [
                          Text(
                            mainText,
                            style: GoogleFonts.poppins(
                              fontSize: 48,
                              color: mainColor,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          SizedBox(height: 30),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              // CO
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "CO",
                                    style: GoogleFonts.poppins(
                                      fontSize: 24,
                                      color: Colors.white,
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      Container(
                                        height: 25,
                                        width: 25,
                                        decoration: BoxDecoration(
                                          color: coValue > 9
                                              ? Colors.redAccent
                                              : coValue > 5
                                              ? Colors.orangeAccent
                                              : const Color(0xFFB1F04E),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      SizedBox(width: 5),
                                      Text(
                                        coValue.toStringAsFixed(2),
                                        style: GoogleFonts.poppins(
                                          fontSize: 36,
                                          color: Colors.white,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      SizedBox(width: 5),
                                      Text(
                                        'ppm',
                                        style: GoogleFonts.poppins(
                                          fontSize: 14,
                                          color: Colors.white,
                                        ),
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
                                    style: GoogleFonts.poppins(
                                      fontSize: 24,
                                      color: Colors.white,
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      Container(
                                        height: 25,
                                        width: 25,
                                        decoration: BoxDecoration(
                                          color: pmValue > 25
                                              ? Colors.redAccent
                                              : pmValue > 15
                                              ? Colors.orangeAccent
                                              : const Color(0xFFB1F04E),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      SizedBox(width: 5),
                                      Text(
                                        pmValue.toStringAsFixed(2),
                                        style: GoogleFonts.poppins(
                                          fontSize: 36,
                                          color: Colors.white,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      SizedBox(width: 5),
                                      Text(
                                        'µg/m³',
                                        style: GoogleFonts.poppins(
                                          fontSize: 14,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  );
                },
              ),

              SizedBox(height: 20),

              Container(
                color: Colors.white,
                child: TabBar(
                  indicatorWeight: 5,
                  indicatorColor: Color(0xFF0D4715),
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
              Expanded(
                child: Container(
                  color: Colors.white,
                  child: TabBarView(
                    children: [
                      SingleChildScrollView(
                        padding: EdgeInsets.all(20),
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
                            SizedBox(height: 15),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 20,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadiusGeometry.circular(10),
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
                                        return const Text(
                                          "Pilih device terlebih dahulu",
                                        );
                                      }

                                      return RealtimeChart(
                                        key: ValueKey(
                                          'co-${vm.selectedDevice!.id}',
                                        ),
                                        type: AirType2.co,
                                        deviceId: vm.selectedDevice!.id,
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: 20),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 20,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadiusGeometry.circular(10),
                                border: Border.all(color: Colors.grey.shade400),
                              ),
                              child: Consumer<HomeViewModel>(
                                key: const ValueKey('co-summary'),
                                builder: (context, vm, _) {
                                  final co = vm.coSummary;

                                  if (vm.isLoadingCO) {
                                    return const Padding(
                                      padding: EdgeInsets.symmetric(
                                        vertical: 20,
                                      ),
                                      child: Center(
                                        child: CircularProgressIndicator(),
                                      ),
                                    );
                                  }

                                  if (co == null) {
                                    return Padding(
                                      padding: EdgeInsets.symmetric(
                                        vertical: 20,
                                      ),
                                      child: Center(
                                        child: Text(
                                          'Data CO belum tersedia',
                                          style: GoogleFonts.poppins(
                                            fontSize: 14,
                                          ),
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
                                      SizedBox(height: 15),
                                      Align(
                                        alignment: Alignment.centerLeft,
                                        child: PopupMenuButton<int>(
                                          offset: const Offset(0, 45),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                          ),

                                          onSelected: (int value) {
                                            vm.changeDuration(value);
                                          },

                                          itemBuilder: (context) =>
                                              [1, 2, 3, 5, 7].map((int day) {
                                                return PopupMenuItem<int>(
                                                  value: day,
                                                  child: Text(
                                                    '$day Hari',
                                                    style: GoogleFonts.poppins(
                                                      fontSize: 14,
                                                    ),
                                                  ),
                                                );
                                              }).toList(),

                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 15,
                                              vertical: 10,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              border: Border.all(
                                                color: Colors.grey.shade400,
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    '${vm.selectedDuration} Hari',
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: GoogleFonts.poppins(
                                                      fontSize: 14,
                                                      color: Colors.black,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 5),
                                                const Icon(
                                                  Icons.keyboard_arrow_down,
                                                  color: Colors.black,
                                                  size: 20,
                                                ),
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
                                      SizedBox(height: 10),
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
                                      SizedBox(height: 5),
                                      Text(
                                        co.ringkasan,
                                        style: GoogleFonts.poppins(
                                          fontSize: 14,
                                        ),
                                        textAlign: TextAlign.justify,
                                      ),
                                      SizedBox(height: 20),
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
                                      SizedBox(height: 5),
                                      Text(
                                        co.rekomendasi,
                                        style: GoogleFonts.poppins(
                                          fontSize: 14,
                                        ),
                                        textAlign: TextAlign.justify,
                                      ),
                                      SizedBox(height: 20),
                                      Column(
                                        children: [
                                          Text(
                                            "CO Min",
                                            style: GoogleFonts.poppins(
                                              fontSize: 24,
                                            ),
                                          ),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                co.min.toString(),
                                                style: GoogleFonts.poppins(
                                                  fontSize: 48,
                                                  color: Colors.blueAccent,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                              SizedBox(width: 5),
                                              Text(
                                                'ppm',
                                                style: GoogleFonts.poppins(
                                                  fontSize: 18,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                      Column(
                                        children: [
                                          Text(
                                            "CO Max",
                                            style: GoogleFonts.poppins(
                                              fontSize: 24,
                                            ),
                                          ),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                co.max.toString(),
                                                style: GoogleFonts.poppins(
                                                  fontSize: 48,
                                                  color: Colors.orange,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                              SizedBox(width: 5),
                                              Text(
                                                'ppm',
                                                style: GoogleFonts.poppins(
                                                  fontSize: 18,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                      Column(
                                        children: [
                                          Text(
                                            "CO Avg",
                                            style: GoogleFonts.poppins(
                                              fontSize: 24,
                                            ),
                                          ),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                co.avg.toString(),
                                                style: GoogleFonts.poppins(
                                                  fontSize: 48,
                                                  color: Colors.purpleAccent,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                              SizedBox(width: 5),
                                              Text(
                                                'ppm',
                                                style: GoogleFonts.poppins(
                                                  fontSize: 18,
                                                ),
                                              ),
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
                      SingleChildScrollView(
                        padding: EdgeInsets.all(20),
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
                            SizedBox(height: 15),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 20,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadiusGeometry.circular(10),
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
                                        return const Text(
                                          "Pilih device terlebih dahulu",
                                        );
                                      }
                                      return RealtimeChart(
                                        key: ValueKey(
                                          'pm-${vm.selectedDevice!.id}',
                                        ),
                                        type: AirType2.pm25,
                                        deviceId: vm.selectedDevice!.id,
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: 20),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 20,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadiusGeometry.circular(10),
                                border: Border.all(color: Colors.grey.shade400),
                              ),
                              child: Consumer<HomeViewModel>(
                                key: const ValueKey('pm25-summary'),
                                builder: (context, vm, _) {
                                  final pm = vm.pm25Summary;

                                  if (vm.isLoadingPM25) {
                                    return const Padding(
                                      padding: EdgeInsets.symmetric(
                                        vertical: 20,
                                      ),
                                      child: Center(
                                        child: CircularProgressIndicator(),
                                      ),
                                    );
                                  }

                                  if (pm == null) {
                                    return Padding(
                                      padding: EdgeInsets.symmetric(
                                        vertical: 20,
                                      ),
                                      child: Center(
                                        child: Text(
                                          'Data PM 2.5 belum tersedia',
                                          style: GoogleFonts.poppins(
                                            fontSize: 14,
                                          ),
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
                                      SizedBox(height: 15),
                                      Align(
                                        alignment: Alignment.centerLeft,
                                        child: PopupMenuButton<int>(
                                          offset: const Offset(0, 45),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                          ),

                                          onSelected: (int value) {
                                            vm.changeDuration(value);
                                          },

                                          itemBuilder: (context) =>
                                              [1, 2, 3, 5, 7].map((int day) {
                                                return PopupMenuItem<int>(
                                                  value: day,
                                                  child: Text(
                                                    '$day Hari',
                                                    style: GoogleFonts.poppins(
                                                      fontSize: 14,
                                                    ),
                                                  ),
                                                );
                                              }).toList(),

                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 15,
                                              vertical: 10,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                              BorderRadius.circular(10),
                                              border: Border.all(
                                                color: Colors.grey.shade400,
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    '${vm.selectedDuration} Hari',
                                                    maxLines: 1,
                                                    overflow:
                                                    TextOverflow.ellipsis,
                                                    style: GoogleFonts.poppins(
                                                      fontSize: 14,
                                                      color: Colors.black,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 5),
                                                const Icon(
                                                  Icons.keyboard_arrow_down,
                                                  color: Colors.black,
                                                  size: 20,
                                                ),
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
                                      SizedBox(height: 10),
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
                                      SizedBox(height: 5),
                                      Text(
                                        pm.ringkasan,
                                        style: GoogleFonts.poppins(
                                          fontSize: 14,
                                        ),
                                        textAlign: TextAlign.justify,
                                      ),
                                      SizedBox(height: 20),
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
                                      SizedBox(height: 5),
                                      Text(
                                        pm.rekomendasi,
                                        style: GoogleFonts.poppins(
                                          fontSize: 14,
                                        ),
                                        textAlign: TextAlign.justify,
                                      ),
                                      SizedBox(height: 20),
                                      Column(
                                        children: [
                                          Text(
                                            "PM 2.5 Min",
                                            style: GoogleFonts.poppins(
                                              fontSize: 24,
                                            ),
                                          ),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                pm.min.toString(),
                                                style: GoogleFonts.poppins(
                                                  fontSize: 48,
                                                  color: Colors.blueAccent,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                              SizedBox(width: 5),
                                              Text(
                                                'µg/m³',
                                                style: GoogleFonts.poppins(
                                                  fontSize: 18,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                      Column(
                                        children: [
                                          Text(
                                            "PM 2.5 Max",
                                            style: GoogleFonts.poppins(
                                              fontSize: 24,
                                            ),
                                          ),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                pm.max.toString(),
                                                style: GoogleFonts.poppins(
                                                  fontSize: 48,
                                                  color: Colors.orange,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                              SizedBox(width: 5),
                                              Text(
                                                'µg/m³',
                                                style: GoogleFonts.poppins(
                                                  fontSize: 18,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                      Column(
                                        children: [
                                          Text(
                                            "PM 2.5 Avg",
                                            style: GoogleFonts.poppins(
                                              fontSize: 24,
                                            ),
                                          ),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                pm.avg.toString(),
                                                style: GoogleFonts.poppins(
                                                  fontSize: 48,
                                                  color: Colors.purpleAccent,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                              SizedBox(width: 5),
                                              Text(
                                                'µg/m³',
                                                style: GoogleFonts.poppins(
                                                  fontSize: 18,
                                                ),
                                              ),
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
            ],
          ),
        ),
      ),
    );
  }
}
