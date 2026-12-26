from pathlib import Path
import re


EXPECTED_APPLICATION_ID = "com.example.bank_holiday_calendar"
KOTLIN_GRADLE = Path("android/app/build.gradle.kts")
GROOVY_GRADLE = Path("android/app/build.gradle")


def replace_once(source: str, pattern: str, replacement: str, label: str) -> str:
    updated, count = re.subn(pattern, replacement, source, count=1, flags=re.MULTILINE)
    if count != 1:
        raise SystemExit(f"Could not configure Android release {label} in generated Gradle file")
    return updated


if KOTLIN_GRADLE.exists():
    path = KOTLIN_GRADLE
    source = path.read_text(encoding="utf-8")
    application_id = re.search(r'applicationId\s*=\s*"([^"]+)"', source)
    if not application_id or application_id.group(1) != EXPECTED_APPLICATION_ID:
        raise SystemExit("Generated Android application ID differs from the existing application ID")

    source = "import java.io.FileInputStream\nimport java.util.Properties\n\n" + source
    properties = '''val releaseSigningProperties = Properties().apply {
    val propertiesFile = rootProject.file("key.properties")
    require(propertiesFile.exists()) { "Release signing properties are missing" }
    load(FileInputStream(propertiesFile))
}

'''
    source = replace_once(source, r"(?m)^android\s*\{", properties + "android {", "properties")
    signing = '''android {
    signingConfigs {
        create("release") {
            keyAlias = releaseSigningProperties["keyAlias"] as String
            keyPassword = releaseSigningProperties["keyPassword"] as String
            storeFile = rootProject.file(releaseSigningProperties["storeFile"] as String)
            storePassword = releaseSigningProperties["storePassword"] as String
        }
    }
'''
    source = replace_once(source, r"(?m)^android\s*\{", signing, "keystore")
    source = replace_once(
        source,
        r'signingConfig\s*=\s*signingConfigs\.getByName\("debug"\)',
        'signingConfig = signingConfigs.getByName("release")',
        "release build type",
    )
elif GROOVY_GRADLE.exists():
    path = GROOVY_GRADLE
    source = path.read_text(encoding="utf-8")
    application_id = re.search(r'applicationId\s+["\']([^"\']+)["\']', source)
    if not application_id or application_id.group(1) != EXPECTED_APPLICATION_ID:
        raise SystemExit("Generated Android application ID differs from the existing application ID")

    properties = '''import java.io.FileInputStream
import java.util.Properties

def releaseSigningProperties = new Properties()
def releasePropertiesFile = rootProject.file("key.properties")
if (!releasePropertiesFile.exists()) {
    throw new GradleException("Release signing properties are missing")
}
releaseSigningProperties.load(new FileInputStream(releasePropertiesFile))

'''
    source = properties + source
    signing = '''android {
    signingConfigs {
        release {
            keyAlias releaseSigningProperties["keyAlias"]
            keyPassword releaseSigningProperties["keyPassword"]
            storeFile rootProject.file(releaseSigningProperties["storeFile"])
            storePassword releaseSigningProperties["storePassword"]
        }
    }
'''
    source = replace_once(source, r"(?m)^android\s*\{", signing, "keystore")
    source = replace_once(
        source,
        r"signingConfig\s+signingConfigs\.debug",
        "signingConfig signingConfigs.release",
        "release build type",
    )
else:
    raise SystemExit("Flutter did not generate an Android app Gradle file")

path.write_text(source, encoding="utf-8")
print(f"Configured signed release for {EXPECTED_APPLICATION_ID}")

