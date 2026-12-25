"""Run after `flutter create`: adds the home-screen widgets and the Arabic app name
to the generated AndroidManifest.xml. Safe to run more than once."""
import pathlib
import sys

path = pathlib.Path("android/app/src/main/AndroidManifest.xml")
s = path.read_text(encoding="utf-8")

if "AyahWidgetProvider" in s:
    print("manifest already patched")
    sys.exit(0)

# App name shown under the icon.
s = s.replace('android:label="mushaf_mufassar"', 'android:label="المصحف المفسَّر"', 1)

# Let home_widget deliver widget taps to the app.
launch = """            <intent-filter>
                <action android:name="es.antonborri.home_widget.action.LAUNCH" />
            </intent-filter>
        </activity>"""
if "</activity>" not in s:
    sys.exit("no </activity> in manifest")
s = s.replace("        </activity>", launch, 1) if "        </activity>" in s else s.replace("</activity>", launch, 1)

receivers = """        <receiver
            android:name=".AyahWidgetProvider"
            android:exported="true"
            android:label="@string/ayah_widget_label">
            <intent-filter>
                <action android:name="android.appwidget.action.APPWIDGET_UPDATE" />
            </intent-filter>
            <meta-data
                android:name="android.appwidget.provider"
                android:resource="@xml/ayah_widget_info" />
        </receiver>
        <receiver
            android:name=".ProgressWidgetProvider"
            android:exported="true"
            android:label="@string/progress_widget_label">
            <intent-filter>
                <action android:name="android.appwidget.action.APPWIDGET_UPDATE" />
            </intent-filter>
            <meta-data
                android:name="android.appwidget.provider"
                android:resource="@xml/progress_widget_info" />
        </receiver>
    </application>"""
if "</application>" not in s:
    sys.exit("no </application> in manifest")
s = s.replace("    </application>", receivers, 1) if "    </application>" in s else s.replace("</application>", receivers, 1)

path.write_text(s, encoding="utf-8")
print("manifest patched")
