Pod::Spec.new do |s|
  s.name             = 'alternate_app_icon'
  s.version          = '0.1.5'
  s.summary          = 'Switch the app icon at runtime on iOS and Android.'
  s.description      = <<-DESC
Switch the app icon at runtime on iOS and Android without closing the app.
                       DESC
  s.homepage         = 'https://github.com/valeriinov/alternate_app_icon'
  s.license          = { :type => 'MIT', :file => '../LICENSE' }
  s.author           = { 'Valerii Novykov' => 'https://github.com/valeriinov' }
  s.source           = { :path => '.' }
  s.source_files = 'alternate_app_icon/Sources/alternate_app_icon/**/*.swift'
  s.dependency 'Flutter'
  s.platform = :ios, '15.0'

  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.0'
  s.resource_bundles = {'alternate_app_icon_privacy' => ['alternate_app_icon/Sources/alternate_app_icon/PrivacyInfo.xcprivacy']}
end
