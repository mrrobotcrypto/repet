import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:workmanager/workmanager.dart';
import 'storage_service.dart';
import 'github_service.dart';
import '../models/activity_model.dart';
import '../models/pet_model.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    
    await _notifications.initialize(
      settings: const InitializationSettings(android: android, iOS: ios),
    );
  }

  static Future<void> showNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    const android = AndroidNotificationDetails(
      'repet_status',
      'Repet Durumu',
      importance: Importance.high,
      priority: Priority.high,
    );
    const ios = DarwinNotificationDetails();
    await _notifications.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(android: android, iOS: ios),
    );
  }
}

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    try {
      final storage = StorageService();
      await storage.init();

      final username = storage.getUsername();
      if (username == null) return true;

      if (storage.shouldSkipToday()) return true;

      final github = GitHubService();
      final result = await github.checkActivity(username);
      
      final pet = storage.loadPet();
      if (pet == null) return true;

      PetModel updatedPet;
      bool needsNotification = false;
      String notifTitle = "";
      String notifBody = "";

      if (result.hasRecentActivity) {
        updatedPet = pet.onCommitDetected(
          newCommits: result.commitCount,
          commitDate: result.lastCommitDate!,
        );
      } else {
        updatedPet = pet.onNoActivity();
        
        if (storage.isNotificationsEnabled()) {
          if (updatedPet.state == PetState.dead && pet.state != PetState.dead) {
            needsNotification = true;
            notifTitle = "💀 Repet Öldü!";
            notifBody = "Pet'ini kaybettin. Onu diriltmek için hemen bir commit at!";
          } else if (updatedPet.health <= 20 && pet.health > 20) {
            needsNotification = true;
            notifTitle = "🔴 Repet Ölmek Üzere!";
            notifBody = "Canı çok azaldı. Onu kurtarmak için sadece birkaç saatin kaldı!";
          } else if (updatedPet.health <= 60 && pet.health > 60) {
            needsNotification = true;
            notifTitle = "🟡 Repet Acıkıyor...";
            notifBody = "24 saattir aktivite yok. Biraz kod yazmaya ne dersin?";
          }
        }
      }

      await storage.savePet(updatedPet);
      await storage.saveActivitySummary(ActivitySummary(
        username: username,
        recentCommitCount: result.commitCount,
        recentPushEventCount: result.pushEventCount,
        lastCommitDate: result.lastCommitDate,
        checkedAt: DateTime.now().toUtc(),
      ));

      if (needsNotification) {
        await NotificationService.init();
        await NotificationService.showNotification(
          id: 1,
          title: notifTitle,
          body: notifBody,
        );
      }

      return true;
    } catch (e) {
      return false;
    }
  });
}

class BackgroundService {
  static const String taskName = "com.repet.health_check";

  static Future<void> init() async {
    await Workmanager().initialize(
      callbackDispatcher,
    );
  }

  static Future<void> registerTask(int hours) async {
    await Workmanager().registerPeriodicTask(
      "1",
      taskName,
      frequency: Duration(hours: hours),
      constraints: Constraints(
        networkType: NetworkType.connected,
      ),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.replace,
    );
  }

  static Future<void> cancelTask() async {
    await Workmanager().cancelAll();
  }
}
