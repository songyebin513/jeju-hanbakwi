import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// 출시용 서명 키 정보. android/key.properties(git 제외)에만 적습니다. 만드는 법은 docs/store-release.md 3-2.
// 왜: 디버그 키는 누구나 같은 키를 갖고 있어, 그 키로 서명한 앱은 진짜인지 가짜인지 구별할 수 없습니다.
val keyProperties = Properties()
val keyPropertiesFile = rootProject.file("key.properties")
val hasReleaseKey = keyPropertiesFile.exists()
if (hasReleaseKey) {
    FileInputStream(keyPropertiesFile).use { keyProperties.load(it) }
}

android {
    namespace = "com.goldmagnet.jeju_hanbakwi"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.goldmagnet.jeju_hanbakwi"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // release 빌드 때 도는 lint(lintVital)를 끕니다.
    // 왜: 새 안드로이드 lint 는 Java 21 함수(List.removeLast)를 써서, Flutter 가 쓰는 JDK 17 에서는
    // 우리 코드가 아닌 url_launcher_android 를 검사하다 스스로 죽어 release APK 를 못 만듭니다.
    // 우리 코드 검사는 `flutter analyze` 가 맡습니다.
    lint {
        checkReleaseBuilds = false
    }

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                keyAlias = keyProperties["keyAlias"] as String
                keyPassword = keyProperties["keyPassword"] as String
                storeFile = file(keyProperties["storeFile"] as String)
                storePassword = keyProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            if (hasReleaseKey) {
                signingConfig = signingConfigs.getByName("release")
            } else {
                // 키가 없는 PC 에서도 에뮬레이터용 release APK 는 만들 수 있게 디버그 키로 대신합니다.
                // 이 파일은 플레이 스토어가 받지 않으므로 출시 전에는 반드시 key.properties 를 만듭니다.
                logger.warn("⚠ android/key.properties 가 없어 release 를 디버그 키로 서명합니다. 스토어에 올릴 수 없습니다.")
                signingConfig = signingConfigs.getByName("debug")
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
