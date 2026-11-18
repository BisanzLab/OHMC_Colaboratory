#!/bin/bash
#SBATCH --job-name humann_bisanz
#SBATCH --nodes=1
#SBATCH --ntasks=20
#SBATCH --mem=100GB
#SBATCH --array=1-97 # the range of samples from the manifest to process. The headerline is not counted. i.e. 1-2 would do the first to samples
#SBATCH --output humann_pipeline.log
#SBATCH --error humann_pipeline.err
#SBATCH --time=48:00:00 #change as needed
#SBATCH --partition=sla-prio # remove for CEHS
#SBATCH --account=one_sc_default # remove for CEHS
#SBATCH --mail-type=START,END,FAIL # remove for CEHS
#SBATCH --mail-user=jpb6325@psu.edu # remove for CEHS

######################################################################################################################################################################################
# Metagenome Pipeline v0.2 JB
# Notes:
# This script can run on either the cehs server, or the roar cluster. If running on the cehs cluster can remove the designated lines from the slurm header before submitting (lines 10, 11, 12, and 13).
# This is controlled from SERVER="ROAR" or SERVER="CEHS" below.
# There are mirrored conda environments on both the cluster and CEHS server, and the metaphlan/humann databases were built on CEHS before transfer to ROAR.
######################################################################################################################################################################################

######################################################################################################################################################################################
# Notes on using ROAR
# -on ROAR large files should go on the scratch directory, but will be cleared off after 30 days. It would be ideal to stage the temporary files and results here but return the final files to work or home
# -Can also use account=open amd remove partition line, as SBATCH --account=open
# -Databases must be resync'd to /scratch each time due to current size exceeding work directory limitations
# -If wanting to run an interactive session to debug can use salloc --nodes=1 --ntasks=4 --mem=32G --time=03:00:00
######################################################################################################################################################################################

######################################################################################################################################################################################
# Notes on using CEHS
# -Must adjust the 
# -Can also use account=open amd remove partition line, as SBATCH --account=open
# -Databases must be resync'd to /scratch each time due to current size exceeding work directory limitations
######################################################################################################################################################################################


######################################################################################################################################################################################
# Installation notes
# MetaPhlAn version 4.1.1 # needed to revert from 4.2.5 (13 Jul 2026) due to compatibility issue. Also needed to pass some manual flags for compatibility from humann...
# humann v4.0.0.alpha.1
# fastp v1.4.0
# kneaddata v0.12.4
# microbecensus 1.1.1
# databases:
# mpa_vJan26_CHOCOPhlAnSGB_202605 # for metaphlan only
# mpa_vOct22_CHOCOPhlAnSGB_202403 # for humann due to compatibility issues
# chocophlan : full = http://huttenhower.sph.harvard.edu/humann_data/chocophlan/chocophlan.v4_alpha.tar.gz
# uniref : uniref90_ec_filtered_diamond = http://huttenhower.sph.harvard.edu/humann_data/uniprot/uniref_ec_filtered/uniref90_annotated_v4_alpha_ec_filtered.tar.gz
# utility_mapping : full = http://huttenhower.sph.harvard.edu/humann_data/full_mapping_v4_alpha.tar.gz
######################################################################################################################################################################################

######################################################################################################################################################################################
# Change log:
# - 17 Nov 2026 - rebuilt from previous version with new installs for environments/databases mirrored on CEHS server and cluster. Note: Humann abundances are now in CPM rather than RPK as before
#
#
#
#
######################################################################################################################################################################################

######################################################################################################################################################################################
# Samples will be loaded from a provided manifest/tsv as below
#Example Manifest
#SampleID	Lib1_F	Lib1_R	Lib2_F	Lib2_R
#McReynolds1_C1_Control	C1_control_CKDN250003824-1A_22THGKLT4_L5_1.fq.gz	C1_control_CKDN250003824-1A_22THGKLT4_L5_2.fq.gz		
#McReynolds1_C2_Control	C2_control_CKDN250003825-1A_22TGMMLT4_L4_1.fq.gz	C2_control_CKDN250003825-1A_22TGMMLT4_L4_2.fq.gz	C2_control_CKDN250003825-1A_22THGKLT4_L5_1.fq.gz	C2_control_CKDN250003825-1A_22THGKLT4_L5_2.fq.gz
#McReynolds1_C3_Control	C3_control_CKDN250003826-1A_22THGHLT4_L3_1.fq.gz	C3_control_CKDN250003826-1A_22THGHLT4_L3_2.fq.gz	C3_control_CKDN250003826-1A_22THGKLT4_L5_1.fq.gz	C3_control_CKDN250003826-1A_22THGKLT4_L5_2.fq.gz
######################################################################################################################################################################################

######################################################################################################################################################################################
# Tasks -> set true or false as desired
SERVER="ROAR" # ROAR or CEHS
RunFastP=true # do QC on reads
RemoveHost=true #Note: adjust as needed below, defaulting to mouse host
HostSpecies="mouse" # can be mouse or human which controls reference genome for removing host reads
KeepQCReads=false # should the QC reads be kept? This might not be preferable for storage reasons, depends on application. Be sure to store the reads somewhere with sufficient storage (i.e. not home directory)
RunMicrobeCensus=true # calculate genome equivalent calculations
RunMetaphlan=true # Should metaphlan be run? Note: do not have this be true if humann is also running as they will be redundant
RunHumann=true # Should humann be run? 

OutDir="/storage/home/jpb6325/MGS6_processed/output"
Reads="/scratch/jpb6325/MGS6_reads/" # a directory containing all fastq files to be processed with no subdirectory structure. This will be the absolute path prefix for the files listed in the manfiest
QCReads="/scratch/jpb6325/MGS6_qcreads/" # this is optional
Manifest="/storage/home/jpb6325/MGS6_processed/MGS6_manifest.tsv" # a tsv file with the following columns: SampleID, Lib1_F, Lib1_R, Lib2_F, Lib2_R where F and R are the forward and reverse reads, and lib1 and lib2 are if the sample was sequenced multiple times
DBlocation="/scratch/jpb6325/humann_databases/" #Where are the humann databases stored, /data/shared/databases/humann_databases on CEHS, likely /scratch/jpb6325/humann_databases/ on roar
######################################################################################################################################################################################

######################################################################################################################################################################################
#Test settings for interactive node on ROAR cluster
#salloc --nodes=1 --ntasks=4 --mem=32G --time=03:00:00
#JobID=1
#ArrayID=2
#Nthreads=4
#MemReq=32
#conda activate humann_17nov2026
######################################################################################################################################################################################


# !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!! !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!! !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!! !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
# !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!                       DO NOT EDIT CODE BELOW HERE                                !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!  
# !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!! !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!! !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!! !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!

######################################################################################################################################################################################
if [[ "$SERVER" == "CEHS" ]]; then
    source /data/shared/conda/etc/profile.d/conda.sh
else
    source /storage/work/jpb6325/conda_lab/etc/profile.d/conda.sh
fi

conda activate humann_17nov2026
JobID=$SLURM_JOB_ID
ArrayID=$(expr $SLURM_ARRAY_TASK_ID + 1)
Nthreads=$SLURM_NPROCS 
MemReq=$SLURM_MEM_PER_NODE
humann_config --update database_folders nucleotide ${DBlocation}/chocophlan/
humann_config --update database_folders protein ${DBlocation}/uniref/
humann_config --update database_folders utility_mapping ${DBlocation}/utility_mapping/

######################################################################################################################################################################################
# Set up directories and logs
mkdir -p $OutDir
mkdir -p $OutDir/logs
WorkDir=$(mktemp -d -p /scratch/${USER}) # putting temp working files on scratch to avoid storage overruns. The folder name is randomly generated

SampleID=$(sed "${ArrayID}q;d" ${Manifest} | cut -f 1)
R1_L1=$(sed "${ArrayID}q;d" ${Manifest} | cut -f 2)
R2_L1=$(sed "${ArrayID}q;d" ${Manifest} | cut -f 3)
R1_L2=$(sed "${ArrayID}q;d" ${Manifest} | cut -f 4)
R2_L2=$(sed "${ArrayID}q;d" ${Manifest} | cut -f 5)
LibNumber=$(if [ "$R2_L2" = "" ]; then echo 1; else echo 2; fi) # to know if there are multiple libraries

echo $(date) Running on $SampleID with $LibNumber lanes and files: $R1_L1 $R2_L1 $R1_L2 $R2_L2 outputing to $OutDir/${SampleID} and temporary storage in $WorkDir >> $OutDir/logs/MGS_MasterLog.txt # dump starts to a master log
exec > ${OutDir}/logs/${SampleID}.log 2> ${OutDir}/logs/${SampleID}.err # move each sample to it's own log
echo $(date) Running on $SampleID 
echo Number of threads: $Nthreads 
echo Memory Usage: $MemReq
 ds~5++6
echo Number of Libraries: $LibNumber 
echo Reads: $R1_L1 $R2_L1 $R1_L2 $R2_L2 
echo Output directory:  $OutDir
echo Temporary directory: $WorkDir
echo Job ID: $JobID
echo Array ID: $ArrayID


#############################################################################################################################################################################################
# Move reads to temp directory
mkdir -p $WorkDir/reads
cp $Reads/${R1_L1} $WorkDir/reads/${SampleID}_L1_R1.fastq.gz
cp $Reads/${R2_L1} $WorkDir/reads/${SampleID}_L1_R2.fastq.gz
if [ "$LibNumber" == "2" ]; then
	cp $Reads/${R1_L2} $WorkDir/reads/${SampleID}_L2_R1.fastq.gz
	cp $Reads/${R2_L2} $WorkDir/reads/${SampleID}_L2_R2.fastq.gz
fi

#############################################################################################################################################################################################
# QC via FastP
if $RunFastP; then
	echo $(date) Starting fastp
	for i in $(seq 1 $LibNumber); do
		mkdir -p $WorkDir/fastpout
		mkdir -p ${OutDir}/fastp
		fastp \
		--in1 $WorkDir/reads/${SampleID}_L${i}_R1.fastq.gz \
		--in2 $WorkDir/reads/${SampleID}_L${i}_R2.fastq.gz \
		--out1 $WorkDir/fastpout/${SampleID}_L${i}_1.fastq.gz \
		--out2 $WorkDir/fastpout/${SampleID}_L${i}_2.fastq.gz \
		--detect_adapter_for_pe \
		--trim_poly_g \
		--cut_front \
		--cut_tail \
		--cut_window_size 4 \
		--cut_mean_quality 20 \
		--length_required 60 \
		--json $OutDir/fastp/${SampleID}_L${i}.json \
		--html $OutDir/fastp/${SampleID}_L${i}.html \
		--thread $Nthreads
		
		mv $WorkDir/fastpout/${SampleID}_L${i}_1.fastq.gz $WorkDir/reads/${SampleID}_L${i}_R1.fastq.gz
		mv $WorkDir/fastpout/${SampleID}_L${i}_2.fastq.gz $WorkDir/reads/${SampleID}_L${i}_R2.fastq.gz
	done
fi


#############################################################################################################################################################################################
# Remove Host Reads using KneadData (bowtie2)
if [ "$HostSpecies" == "mouse" ]; then 
	KNDB=${DBlocation}/hostdbs/mouse
elif [ "$HostSpecies" == "human" ]; then
	KNDB=${DBlocation}/hostdbs/human
fi

if $RemoveHost; then
	echo $(date) Starting hostgenome removal
	for i in $(seq 1 $LibNumber); do
		kneaddata \
		--bypass-trim \
		--bypass-trf \
		--remove-intermediate-output \
		--threads $Nthreads \
		--scratch $WorkDir \
		-db $KNDB \
		--input1 $WorkDir/reads/${SampleID}_L${i}_R1.fastq.gz \
		--input2 $WorkDir/reads/${SampleID}_L${i}_R2.fastq.gz \
		--output $WorkDir/hosttrim \
		--output-prefix $SampleID
		
		pigz -p $Nthreads -c $WorkDir/hosttrim/${SampleID}_paired_1.fastq > $WorkDir/reads/${SampleID}_L${i}_R1.fastq.gz
		pigz -p $Nthreads -c $WorkDir/hosttrim/${SampleID}_paired_2.fastq > $WorkDir/reads/${SampleID}_L${i}_R2.fastq.gz
	done
	 
fi

#############################################################################################################################################################################################
#Move Reads if needed
if $KeepQCReads; then
	mkdir -p $QCReads
	for i in $(seq 1 $LibNumber); do
		cp $WorkDir/reads/${SampleID}_L${i}_R1.fastq.gz ${QCReads}/${SampleID}_L${i}_R1.fastq.gz
		cp $WorkDir/reads/${SampleID}_L${i}_R2.fastq.gz ${QCReads}/${SampleID}_L${i}_R2.fastq.gz
	done
fi

#############################################################################################################################################################################################
# Merge reads if needed
if [ "$LibNumber" == "2" ]; then
	echo $(date) Merging Reads
	zcat $WorkDir/reads/${SampleID}_L1_R1.fastq.gz $WorkDir/reads/${SampleID}_L2_R1.fastq.gz > $WorkDir/reads/${SampleID}_R1.fastq
	zcat $WorkDir/reads/${SampleID}_L1_R2.fastq.gz $WorkDir/reads/${SampleID}_L2_R2.fastq.gz > $WorkDir/reads/${SampleID}_R2.fastq

else
	echo $(date) Renaming Reads
	zcat $WorkDir/reads/${SampleID}_L1_R1.fastq.gz > $WorkDir/reads/${SampleID}_R1.fastq
	zcat $WorkDir/reads/${SampleID}_L1_R2.fastq.gz > $WorkDir/reads/${SampleID}_R2.fastq
fi

cat $WorkDir/reads/${SampleID}_R1.fastq $WorkDir/reads/${SampleID}_R2.fastq > $WorkDir/reads/${SampleID}_humann.fastq

#############################################################################################################################################################################################
# Microbecensus -> requires python 2.7 so in own environment
if $RunMicrobeCensus; then
	conda activate microbecensus
	echo $(date) Starting copy number estimations
	mkdir -p ${OutDir}/microbecensus
	run_microbe_census.py -v -t $Nthreads $WorkDir/reads/${SampleID}_R1.fastq,$WorkDir/reads/${SampleID}_R2.fastq ${OutDir}/microbecensus/${SampleID}.microbecensus
	conda deactivate
fi

#############################################################################################################################################################################################
# Metaphlan
if $RunMetaphlan; then
	echo $(date) Starting metaphlan
	METAPHLAN_DB_DIR=${DBlocation}/mpa_vJan26_CHOCOPhlAnSGB_202605 
	mkdir -p ${OutDir}/metaphlan
	mkdir -p $WorkDir/metaphlan_scratch
	metaphlan $WorkDir/reads/${SampleID}_humann.fastq \
	--output_file $OutDir/metaphlan/${SampleID}.metaphlan \
	--bowtie2db $METAPHLAN_DB_DIR \
	--unclassified_estimation \
	--add_viruses \
	--no_map \
	--input_type fastq \
	--offline \
	--sample_id $SampleID \
	--nproc $Nthreads \
	--tmp_dir $WorkDir/metaphlan_scratch
fi

#############################################################################################################################################################################################
# Humann
if $RunHumann; then
	echo $(date) Starting Humann
	METAPHLAN_DB_DIR=${DBlocation}/mpa_vOct22_CHOCOPhlAnSGB_202403 
	mkdir -p $WorkDir/humann
	humann \
	--input $WorkDir/reads/${SampleID}_humann.fastq \
	--output $WorkDir/humann/$SampleID \
	--threads $Nthreads \
	--input-format fastq \
	--verbose \
	--metaphlan-options="--bowtie2db $METAPHLAN_DB_DIR --index mpa_vOct22_CHOCOPhlAnSGB_202403 -t rel_ab_w_read_stats --offline" \
	--output-basename $SampleID
	
	mkdir -p $OutDir/humann
	cp $WorkDir/humann/${SampleID}/*tsv $OutDir/humann/
	#cp $WorkDir/humann/${SampleID}/${SampleID}_humann_temp/${SampleID}_metaphlan_bugs_list.tsv $OutDir/humann/
	
fi

#############################################################################################################################################################################################
echo $(date) Finished $SampleID 
rm -r $WorkDir