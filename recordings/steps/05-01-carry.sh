say "Module 5 / step 1: carry the package and the owh image across (scp stands in for your transfer media)"
run 'sha256sum sno422-base.tar.gz | tee sno422-base.tar.gz.sha256'
run 'podman save localhost/owh:latest | gzip > owh-image.tar.gz; ls -lh owh-image.tar.gz'
run 'time scp -q sno422-base.tar.gz sno422-base.tar.gz.sha256 owh-image.tar.gz lab:'
say "On the disconnected host: verify the checksum, then load the owh image"
run 'ssh lab "sha256sum -c sno422-base.tar.gz.sha256 && podman load -q -i owh-image.tar.gz && podman images localhost/owh"'
