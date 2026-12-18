# Put first on the load path (RUBYOPT=-I) to boot the app as on a machine without libvips, such
# as the release job's runner: ruby-vips raises this LoadError from FFI when it cannot open it.
raise LoadError, "Could not open library 'libvips.so.42': cannot open shared object file"
