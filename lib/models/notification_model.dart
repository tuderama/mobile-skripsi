class NotificationModel {
  final int id;
  final String message; // Sesuaikan dengan kolom database Anda (misal: 'title' atau 'body')
  final String createdAt;

  NotificationModel({
    required this.id,
    required this.message,
    required this.createdAt
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id'],
      // Pastikan key ini sesuai dengan kolom di tabel database Laravel Anda
      message: json['message'] ?? 'Info baru',
      createdAt: json['created_at'] ?? '',
    );
  }
}