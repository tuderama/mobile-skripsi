import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_skripsi/viewModels/profile_viewModel.dart';
import 'package:provider/provider.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProfileViewModel>();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, size: 30),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Image(image: AssetImage('image/logo.png'), width: 80),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            child: Center(
              child: Column(
                children: [
                  const SizedBox(height: 20),

                  Text(
                    "Profil Pengguna",
                    style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 10),

                  CircleAvatar(
                    radius: 75,
                    backgroundImage:
                        vm.user?.image != null && vm.user!.image.isNotEmpty
                        ?
                        // NetworkImage(
                        //     'http://10.0.2.2:8000/storage/${vm.user!.image}',
                        //   )
                        // NetworkImage(
                        //   'http://172.20.10.11:8000/storage/${vm.user!.image}',
                        // )
                        NetworkImage(
                          'https://orientation-mitsubishi-tool-group.trycloudflare.com/storage/${vm.user!.image}',
                        )
                        : const AssetImage('image/profil.png') as ImageProvider,
                  ),

                  TextButton(
                    onPressed: () {
                      final vm = context.read<ProfileViewModel>();

                      showModalBottomSheet(
                        context: context,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(20),
                          ),
                        ),
                        builder: (context) {
                          return Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 40,
                                  height: 4,
                                  margin: const EdgeInsets.only(bottom: 20),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade400,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),

                                Text(
                                  "Ubah Foto Profil",
                                  style: GoogleFonts.poppins(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),

                                const SizedBox(height: 20),

                                ListTile(
                                  leading: const Icon(Icons.photo_library),
                                  title: const Text("Pilih dari Galeri"),
                                  onTap: () async {
                                    Navigator.pop(context);
                                    await vm.updateProfileImage(
                                      ImageSource.gallery,
                                    );
                                  },
                                ),

                                ListTile(
                                  leading: const Icon(Icons.camera_alt),
                                  title: const Text("Ambil dari Kamera"),
                                  onTap: () async {
                                    Navigator.pop(context);
                                    await vm.updateProfileImage(
                                      ImageSource.camera,
                                    );
                                  },
                                ),

                                const SizedBox(height: 10),
                              ],
                            ),
                          );
                        },
                      );
                    },
                    child: const Text("Ubah foto profile"),
                  ),

                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 30),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 30,
                      vertical: 20,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.grey.shade400),
                    ),
                    child: Column(
                      children: [
                        /// NAMA
                        TextField(
                          controller: vm.nameController,
                          style: GoogleFonts.poppins(fontSize: 16),
                          decoration: InputDecoration(
                            labelText: "Nama",
                            labelStyle: GoogleFonts.poppins(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),

                        const SizedBox(height: 10),

                        /// EMAIL
                        TextField(
                          controller: vm.emailController,
                          style: GoogleFonts.poppins(fontSize: 16),
                          decoration: InputDecoration(
                            labelText: "Email",
                            labelStyle: GoogleFonts.poppins(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        SizedBox(height: 10),
                        TextField(
                          controller: vm.oldPasswordController,
                          obscureText: true,
                          style: GoogleFonts.poppins(fontSize: 16),
                          decoration: InputDecoration(
                            labelText: "Password Lama",
                            labelStyle: GoogleFonts.poppins(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        SizedBox(height: 10),
                        TextField(
                          controller: vm.newPasswordController,
                          obscureText: true,
                          style: GoogleFonts.poppins(fontSize: 16),
                          decoration: InputDecoration(
                            labelText: "Password Baru",
                            labelStyle: GoogleFonts.poppins(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        SizedBox(height: 10),
                        TextField(
                          controller: vm.confirmPasswordController,
                          obscureText: true,
                          style: GoogleFonts.poppins(fontSize: 16),
                          decoration: InputDecoration(
                            labelText: "Konfirmasi Password",
                            labelStyle: GoogleFonts.poppins(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        SizedBox(height: 30),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: () {
                              vm.updateProfile(context);
                            },
                            style: ButtonStyle(
                              backgroundColor: const WidgetStatePropertyAll(
                                Color(0xFF0D4715),
                              ),
                              shape: WidgetStatePropertyAll(
                                RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              padding: const WidgetStatePropertyAll(
                                EdgeInsets.symmetric(vertical: 14),
                              ),
                            ),
                            child: Text(
                              "Save New Profile",
                              style: GoogleFonts.poppins(fontSize: 16),
                            ),
                          ),
                        ),
                        SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            style: ButtonStyle(
                              backgroundColor: const WidgetStatePropertyAll(
                                Colors.red,
                              ),
                              shape: WidgetStatePropertyAll(
                                RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              padding: const WidgetStatePropertyAll(
                                EdgeInsets.symmetric(vertical: 14),
                              ),
                            ),
                            onPressed: () {
                              final parentContext =
                                  context; // ✅ context ProfilePage

                              showDialog(
                                context: parentContext,
                                builder: (dialogContext) => AlertDialog(
                                  title: Text(
                                    "Konfirmasi Logout",
                                    style: GoogleFonts.poppins(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  content: Text(
                                    "Apakah kamu yakin ingin logout?",
                                    style: GoogleFonts.poppins(),
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(dialogContext),
                                      child: Text(
                                        "Batal",
                                        style: GoogleFonts.poppins(),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        Navigator.pop(dialogContext);
                                        parentContext
                                            .read<ProfileViewModel>()
                                            .logout(parentContext);
                                      },
                                      child: Text(
                                        "Logout",
                                        style: GoogleFonts.poppins(
                                          fontWeight: FontWeight.w600,
                                          color: Colors.red,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                            child: Text(
                              "Logout",
                              style: GoogleFonts.poppins(fontSize: 16),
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
          Consumer<ProfileViewModel>(
            builder: (context, vm, _) {
              if (!vm.isLoading) return SizedBox.shrink();
              return Container(
                color: Colors.black.withOpacity(0.3),
                child: Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
