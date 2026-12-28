array=(99 98 97)
pwd_path=$(pwd)
image_type=`basename $(pwd)`
qcow2_file=$(ls *.qcow2)
dst_path=$(pwd)/../../vm/
kernel_version=${1:-smb-kernel}

	# echo "-drive file=nvme1,if=none,format=raw,cache=writeback,file.locking=off,id=b_nvme_1 \\" >> ${dst_path}/${element}.${image_type}/start.sh
	# echo "-device nvme,drive=b_nvme_1,serial=d_b_nvme_1 \\" >> ${dst_path}/${element}.${image_type}/start.sh
	# echo "-drive file=nvme2,if=none,format=raw,cache=writeback,file.locking=off,id=b_nvme_2 \\" >> ${dst_path}/${element}.${image_type}/start.sh
	# echo "-device nvme,drive=b_nvme_2,serial=d_b_nvme_2 \\" >> ${dst_path}/${element}.${image_type}/start.sh
for element in ${array[@]}
do
	cd $pwd_path
	if [ ! -d "${dst_path}/${element}.${image_type}" ]
	then
		echo "*******************${element}.${image_type}: path do not exist************"
		exit 1
	fi
	rm ${dst_path}/${element}.${image_type}/image.qcow2 -rf
	qemu-img create -F qcow2 -b $(pwd)/${qcow2_file} -f qcow2 ${dst_path}${element}.${image_type}/image.qcow2
	if [ $? -ne 0 ]
	then
		exit 1
	fi

	cp start.sh ${dst_path}/${element}.${image_type}/start.sh
	sed -i "s/^kernel_version=.*/kernel_version=${kernel_version}/g" ${dst_path}/${element}.${image_type}/start.sh

	cd ${dst_path}/${element}.${image_type}/
	rm -rf 1 2 3
	fallocate -l 5G 1
	fallocate -l 5G 2
done

echo "###############successful####################"
