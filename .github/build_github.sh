# copy lc
wget https://github.com/VyNEX/dylibify/releases/download/1.0/dylibify
chmod +x dylibify
brew install ldid

# move lc to working folder
mv "$archive_path.xcarchive/Products/Applications" Payload

# temporarily move sidestore support framrwork to tmp before zip
mkdir tmp
mv Payload/VyNEX.app/Frameworks/SideStoreSupport.framework ./tmp

zip -r "$scheme.ipa" "Payload" -x "._*" -x ".DS_Store" -x "__MACOSX"

mv ./tmp/SideStoreSupport.framework Payload/VyNEX.app/Frameworks

# put sidestore related keys into Info.plist and settings bundle
/usr/libexec/PlistBuddy -c 'Add :ALTAppGroups array' ./Payload/VyNEX.app/Info.plist
/usr/libexec/PlistBuddy -c 'Add :ALTAppGroups: string group.com.SideStore.SideStore' ./Payload/VyNEX.app/Info.plist

/usr/libexec/PlistBuddy -c "Add :CFBundleURLTypes:1 dict" ./Payload/VyNEX.app/Info.plist
/usr/libexec/PlistBuddy -c "Add :CFBundleURLTypes:1:CFBundleURLName string com.kdt.vynex.sidestoreurlscheme" ./Payload/VyNEX.app/Info.plist
/usr/libexec/PlistBuddy -c "Add :CFBundleURLTypes:1:CFBundleURLSchemes array" ./Payload/VyNEX.app/Info.plist
/usr/libexec/PlistBuddy -c "Add :CFBundleURLTypes:1:CFBundleURLSchemes:0 string sidestore" ./Payload/VyNEX.app/Info.plist
/usr/libexec/PlistBuddy -c "Add :CFBundleURLTypes:2 dict" ./Payload/VyNEX.app/Info.plist
/usr/libexec/PlistBuddy -c "Add :CFBundleURLTypes:2:CFBundleURLName string com.kdt.vynex.sidestorebackupurlscheme" ./Payload/VyNEX.app/Info.plist
/usr/libexec/PlistBuddy -c "Add :CFBundleURLTypes:2:CFBundleURLSchemes array" ./Payload/VyNEX.app/Info.plist
/usr/libexec/PlistBuddy -c "Add :CFBundleURLTypes:2:CFBundleURLSchemes:0 string sidestore-com.kdt.vynex" ./Payload/VyNEX.app/Info.plist

/usr/libexec/PlistBuddy -c "Add :INIntentsSupported array" ./Payload/VyNEX.app/Info.plist
/usr/libexec/PlistBuddy -c "Add :INIntentsSupported:0 string RefreshAllIntent" ./Payload/VyNEX.app/Info.plist
/usr/libexec/PlistBuddy -c "Add :INIntentsSupported:1 string ViewAppIntent" ./Payload/VyNEX.app/Info.plist
/usr/libexec/PlistBuddy -c "Add :NSUserActivityTypes array" ./Payload/VyNEX.app/Info.plist
/usr/libexec/PlistBuddy -c "Add :NSUserActivityTypes:0 string RefreshAllIntent" ./Payload/VyNEX.app/Info.plist
/usr/libexec/PlistBuddy -c "Add :NSUserActivityTypes:1 string ViewAppIntent" ./Payload/VyNEX.app/Info.plist

/usr/libexec/PlistBuddy -c "Add :PreferenceSpecifiers:3:Type string PSToggleSwitchSpecifier" ./Payload/VyNEX.app/Settings.bundle/Root.plist
/usr/libexec/PlistBuddy -c "Add :PreferenceSpecifiers:3:Title string Open SideStore" ./Payload/VyNEX.app/Settings.bundle/Root.plist
/usr/libexec/PlistBuddy -c "Add :PreferenceSpecifiers:3:Key string LCOpenSideStore" ./Payload/VyNEX.app/Settings.bundle/Root.plist
/usr/libexec/PlistBuddy -c "Add :PreferenceSpecifiers:3:DefaultValue bool false" ./Payload/VyNEX.app/Settings.bundle/Root.plist

# download SideStore
cd tmp
wget https://github.com/VyNEX/SideStore/releases/download/nightly/SideStore.ipa
unzip SideStore.ipa
cd ..

# SideStore
mv ./tmp/Payload/SideStore.app ./Payload/VyNEX.app/Frameworks/SideStoreApp.framework
./dylibify ./Payload/VyNEX.app/Frameworks/SideStoreApp.framework/SideStore ./Payload/VyNEX.app/Frameworks/SideStoreApp.framework/SideStore.dylib
rm ./Payload/VyNEX.app/Frameworks/SideStoreApp.framework/SideStore
mv ./Payload/VyNEX.app/Frameworks/SideStoreApp.framework/SideStore.dylib ./Payload/VyNEX.app/Frameworks/SideStoreApp.framework/SideStore
ldid -S"" ./Payload/VyNEX.app/Frameworks/SideStoreApp.framework/SideStore
cp ./.github/sidelc/LCAppInfo.plist ./Payload/VyNEX.app/Frameworks/SideStoreApp.framework/

# copy intents
cp ./Payload/VyNEX.app/Frameworks/SideStoreApp.framework/Intents.intentdefinition ./Payload/VyNEX.app/
cp ./Payload/VyNEX.app/Frameworks/SideStoreApp.framework/ViewApp.intentdefinition ./Payload/VyNEX.app/
cp -r ./Payload/VyNEX.app/Frameworks/SideStoreApp.framework/Metadata.appintents ./Payload/VyNEX.app/Metadata.appintents
sed -i '' 's/9SideStore20RefreshAllAppsIntentV/16SideStoreSupport20RefreshAllAppsIntentV/g' ./Payload/VyNEX.app/Metadata.appintents/extract.actionsdata
sed -i '' 's/9SideStore26RefreshAllAppsWidgetIntentV/16SideStoreSupport26RefreshAllAppsWidgetIntentV/g' ./Payload/VyNEX.app/Metadata.appintents/extract.actionsdata

# AltWidgetExtension
mv ./Payload/VyNEX.app/Frameworks/SideStoreApp.framework/PlugIns/AltWidgetExtension.appex ./Payload/VyNEX.app/PlugIns/LiveWidgetExtension.appex
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier com.kdt.vynex.LiveWidget"  ./Payload/VyNEX.app/PlugIns/LiveWidgetExtension.appex/Info.plist
/usr/libexec/PlistBuddy -c "Set :CFBundleExecutable LiveWidgetExtension"  ./Payload/VyNEX.app/PlugIns/LiveWidgetExtension.appex/Info.plist
mv ./Payload/VyNEX.app/PlugIns/LiveWidgetExtension.appex/AltWidgetExtension ./Payload/VyNEX.app/PlugIns/LiveWidgetExtension.appex/LiveWidgetExtension

# Sign
rm -r .zsign_cache
find payloadlc/Payload -type d -name "_CodeSignature" -exec rm -r {} +

ldid -S.github/sidelc/LiveWidgetExtension_adhoc.xml ./Payload/VyNEX.app/PlugIns/LiveWidgetExtension.appex/LiveWidgetExtension

# package
zip -r "$scheme+SideStore.ipa" "Payload" -x "._*" -x ".DS_Store" -x "__MACOSX"