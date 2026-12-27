import java.util.Properties

plugins { id("com.android.application") }

android {
    namespace = "com.denncoffee.animalgifts"
    compileSdk { version = release(37) { minorApiLevel = 2 } }

    defaultConfig {
        applicationId = "com.denncoffee.animalgifts"
        // Android 5.0 (2014). App không dùng thư viện ngoài nào nên chạy được tới đây mà không phải bù gì.
        minSdk = 21
        targetSdk = 36
        versionCode = 1
        versionName = "1.0.0"
    }

    // Tên, chữ 25 tiếng, giọng đọc, cờ: dùng chung một chỗ với bản iOS.
    sourceSets["main"].assets.directories.add("../../chung")
    androidResources { noCompress += "m4a" }

    val ks = Properties().apply {
        val f = rootProject.file("keystore.properties")
        if (f.exists()) f.inputStream().use { load(it) }
    }
    signingConfigs {
        if (ks.containsKey("storeFile")) create("release") {
            storeFile = rootProject.file(ks.getProperty("storeFile"))
            storePassword = ks.getProperty("storePassword")
            keyAlias = ks.getProperty("keyAlias")
            keyPassword = ks.getProperty("keyPassword")
            enableV1Signing = true   // Android 5–6 chỉ đọc chữ ký v1
        }
    }
    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"))
            signingConfigs.findByName("release")?.let { signingConfig = it }
        }
    }
    // Mỗi máy tải đủ 25 tiếng: chữ + giọng nằm trong assets, không tách theo ngôn ngữ máy.
    bundle { language { enableSplit = false } }
}

dependencies {
    testImplementation("junit:junit:4.13.2")
    testImplementation("org.json:json:20250517")
}
