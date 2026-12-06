Pod::Spec.new do |s|
  s.name             = 'spoken_alert'
  s.version          = '0.1.0'
  s.summary          = 'Speaks Map Minder reminders through the current audio route.'
  s.description      = 'Local plugin for Map Minder.'
  s.homepage         = 'https://example.invalid/spoken_alert'
  s.license          = { :type => 'Proprietary' }
  s.author           = { 'Map Minder' => 'dev@example.invalid' }
  s.source           = { :path => '.' }
  s.source_files     = 'Classes/**/*'
  s.dependency 'Flutter'
  s.platform         = :ios, '15.0'
  s.swift_version    = '5.0'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
end
