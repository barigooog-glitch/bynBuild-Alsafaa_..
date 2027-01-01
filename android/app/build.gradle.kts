plugins {
    id("com.android.application")
    // يجب تطبيق إضافة Flutter بعد إضافة أندرويد.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "dz.alsafa.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "dz.alsafa.app"
        minSdk = maxOf(flutter.minSdkVersion, 24) // تتطلبه مكتبة الإعلانات
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // مفتاح التوقيع الثابت يأتي من متغيرات البيئة (أسرار GitHub)، ولا يُرفع إلى المستودع.
    val keystore: String? = System.getenv("ALSAFA_KEYSTORE")
    signingConfigs {
        if (keystore != null) {
            create("release") {
                storeFile = file(keystore)
                storePassword = System.getenv("ALSAFA_KEYSTORE_PASSWORD")
                keyAlias = System.getenv("ALSAFA_KEY_ALIAS")
                keyPassword = System.getenv("ALSAFA_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            // بدون المفتاح يُوقَّع تجريبياً: يصلح للتجربة فقط ولا يقبل التحديث فوقه.
            signingConfig = signingConfigs.getByName(if (keystore != null) "release" else "debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    implementation("androidx.core:core-ktx:1.15.0")
}

flutter {
    source = "../.."
}
