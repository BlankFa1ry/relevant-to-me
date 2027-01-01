import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// 正式发布签名：密钥永远不进代码 / 文档。
// 1) 本地：android/key.properties（已 .gitignore，仅存在本机）；
// 2) CI：不落盘 key.properties，直接用环境变量注入（优先于 key.properties）：
//    RELEVANT_TO_ME_STORE_PASSWORD / RELEVANT_TO_ME_KEY_PASSWORD / RELEVANT_TO_ME_KEY_ALIAS / RELEVANT_TO_ME_STORE_FILE
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}
fun signingValue(envName: String, propName: String): String? {
    val fromEnv = System.getenv(envName)?.trim()
    if (!fromEnv.isNullOrEmpty()) return fromEnv
    val fromProp = keystoreProperties[propName]?.toString()?.trim()
    return if (fromProp.isNullOrEmpty()) null else fromProp
}

android {
    namespace = "dev.relevance.relevant_to_me"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "dev.relevance.relevant_to_me"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        ndk {
            // 端侧语义模型只用 CPU 推理，不需要为 x86 构建 onnxruntime
            abiFilters += listOf("arm64-v8a", "armeabi-v7a", "x86_64")
        }
    }

    signingConfigs {
        create("release") {
            keyAlias = signingValue("RELEVANT_TO_ME_KEY_ALIAS", "keyAlias")
            keyPassword = signingValue("RELEVANT_TO_ME_KEY_PASSWORD", "keyPassword")
            storeFile = signingValue("RELEVANT_TO_ME_STORE_FILE", "storeFile")?.let { file(it) }
            storePassword = signingValue("RELEVANT_TO_ME_STORE_PASSWORD", "storePassword")
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
            isMinifyEnabled = false
            isShrinkResources = false
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    // 端侧语义引擎：ONNX Runtime（CPU）
    implementation("com.microsoft.onnxruntime:onnxruntime-android:1.20.0")
}

flutter {
    source = "../.."
}