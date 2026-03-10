# Uncomment the next line to define a global platform for your project
platform :ios, '15.0'

target 'EyezonBusiness' do
  # Comment the next line if you don't want to use dynamic frameworks
  use_frameworks!
  
  # Pods for EyezonBusiness
  pod 'RxSwift'
  pod 'RxCocoa'
  pod 'RxDataSources'
  pod 'RxKeyboard'
  pod 'RxAlamofire'
  pod 'Firebase/Analytics'
  pod 'Firebase/Storage'
  pod 'Firebase/Crashlytics'
  pod 'FirebaseCoreDiagnostics'
  pod 'SwiftyJSON'
  pod 'JSONModel'
  pod 'Socket.IO-Client-Swift'
  pod 'SocketRocket'
  pod 'SDWebImage'
  pod 'FDWaveformView'
  pod 'Lightbox'
  pod 'R.swift', '~> 6.1.0'
  pod 'ActiveLabel'
  pod 'lottie-ios'
  
  target 'EyezonBusinessTests' do
    inherit! :search_paths
    # Pods for testing
  end
  
  target 'EyezonBusinessUITests' do
    inherit! :search_paths
    # Pods for testing
  end
end


target 'EyezonScreenShare' do
  use_frameworks!
  
  pod 'SocketRocket'
  pod 'RxAlamofire'
  pod 'JSONModel'
  
end

post_install do |installer|
   installer.pods_project.targets.each do |target|
    target.build_configurations.each do |config|
      config.build_settings["EXCLUDED_ARCHS[sdk=iphonesimulator*]"] = "arm64 i386"
      config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '13.0'
   end
   end
 end
