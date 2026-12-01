bootc --source-imgref registry:$REGISTRY/$OWNER/silverblue:latest --target-imgref $REGISTRY/$OWNER/silverblue:latest
%post --erroronfail
if [ -d /sys/firmware/efi/efivars ]; then
  mokutil --generate-hash=universalblue > /tmp/mok.hash
  mokutil --import /etc/pki/akmods/certs/akmods-ublue.der --hash-file /tmp/mok.hash
  rm -f /tmp/mok.hash
fi
%end
