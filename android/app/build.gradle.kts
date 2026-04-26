plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.my_gps_app"
    // 최신 라이브러리 요구사항에 맞춤
    compileSdk = 36

    defaultConfig {
        applicationId = "com.example.my_gps_app"
        minSdk = flutter.minSdkVersion
        targetSdk = 36
        versionCode = 1
        versionName = "1.4.2"
    }

    compileOptions {
        // Java 버전을 21로 올립니다.
        sourceCompatibility = JavaVersion.VERSION_21
        targetCompatibility = JavaVersion.VERSION_21
    }

    kotlinOptions {
        // Kotlin 버전도 Java와 똑같이 21로 맞춥니다.
        jvmTarget = "21"
    }
}

dependencies {
    implementation("org.jetbrains.kotlin:kotlin-stdlib")
}
