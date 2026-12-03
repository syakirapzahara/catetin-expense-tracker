# AndroidManifest.xml — potongan yang perlu ditambahkan

Saat `flutter create` sudah dijalankan, buka file ini dan tambahkan potongan di bawah ke dalam tag `<application>` di `android/app/src/main/AndroidManifest.xml`.

```xml
<!-- NotificationListenerService untuk baca notif pembayaran -->
<service
    android:name=".NotificationService"
    android:label="@string/app_name"
    android:permission="android.permission.BIND_NOTIFICATION_LISTENER_SERVICE"
    android:exported="true">
    <intent-filter>
        <action android:name="android.service.notification.NotificationListenerService" />
    </intent-filter>
</service>
```

Setelah ditambahkan, struktur `<application>` akan seperti ini:

```xml
<application
    android:label="catetin"
    android:icon="@mipmap/ic_launcher">

    <activity ...>
        <!-- ... -->
    </activity>

    <!-- Tambahkan di sini -->
    <service
        android:name=".NotificationService"
        ...>
        <intent-filter>
            <action android:name="android.service.notification.NotificationListenerService" />
        </intent-filter>
    </service>

</application>
```

## Cara copy file Kotlin

Setelah `flutter create mobile` (atau scaffold dibuat), copy dua file Kotlin ke:

```
android/app/src/main/kotlin/com/catetin/app/NotificationService.kt
android/app/src/main/kotlin/com/catetin/app/MainActivity.kt
```

Dua file ini ada di folder `mobile/android_src/app/src/main/kotlin/com/catetin/app/` di repo ini.
