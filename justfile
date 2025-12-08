# print just recipes
default:
    just -l

# remove all outputs
clean:
    rm -rf LuGRE LuGRE.zip acquisition-results sigmf

# create a venv containg gnss-dsp
venv:
    uv venv --clear
    uv pip install "gnss-dsp[matplotlib]"

# run everything
all: fetch-data convert-sigmf acquire-gps doppler-spread doppler-spread-sim op76

# download dataset from Zenodo
fetch-data:
    rm -f LuGRE.zip
    wget https://zenodo.org/records/16411687/files/LuGRE.zip
    chmod -R u+w LuGRE || true
    rm -rf LuGRE
    unzip LuGRE.zip
    chmod -R u+w LuGRE || true
    rm -f LuGRE.zip

# convert IQ data to SigMF format
convert-sigmf:
    rm -rf sigmf
    mkdir -p sigmf
    for file in LuGRE/L0/IQS/*.bin; \
        do uv run qascom_to_sigmf.py "$file" "sigmf/$(basename -s .bin $file).sigmf-data"; \
        done

# acquire GPS
acquire-gps:
    rm -rf acquisition-results
    for file in sigmf/IQS_L1_*.sigmf-meta; \
        do DIR="acquisition-results/$(basename -s .sigmf-meta $file)"; \
        gnss-acquisition --remove-half-lsb-bias \
            --json-output "${DIR}/gps-acquisition.json" \
            --plots-dir "$DIR" \
            --min-doppler=-25e3 \
            --max-doppler=25e3 \
            --prns-per-block 2 \
            "$file"; \
        done

# fine analysis of Doppler spread in OP78_1 dataset
doppler-spread:
    DIR="acquisition-results/doppler-spread"; \
    FILE="sigmf/IQS_L1_20250316_221128_300MS_S_OP78_1.sigmf-data"; \
    for offset in $(seq 0 1 280); \
        do printf -v offset_fmt "%03d" $offset; \
        OUTDIR="${DIR}/offset_${offset_fmt}"; \
        gnss-acquisition --remove-half-lsb-bias \
            --json-output "${DIR}/${offset_fmt}.json" \
            --plots-dir "$OUTDIR" \
            --coherent-integration 10e-3 \
            --min-doppler=2500 \
            --max-doppler=3500 \
            --max-delay 1e-3 \
            --caf-time-center 712e-6 \
            --min-snr=-2 \
            --max-snr 50 \
            --caf-doppler-span=10e3 \
            --doppler-oversampling 8 \
            --prns 12 \
            --non-coherent-integrations 1 \
            --time-offset ${offset}e-3 \
            "$FILE"; \
    done; \
    ffmpeg -y -framerate 10 -pattern_type glob \
        -i 'acquisition-results/doppler-spread/offset_*/CAF_G12.png' \
        -pix_fmt yuv420p -c:v libx265 -crf 18 -preset veryslow \
        "${DIR}/CAF_G12.mp4"

# Doppler spread analysis with simulated data
doppler-spread-sim:
    DIR="acquisition-results/doppler-spread-sim"; \
    for offset in $(seq 0 1 280); \
        do printf -v offset_fmt "%03d" $offset; \
        OUTDIR="${DIR}/offset_${offset_fmt}"; \
        gnss-acquisition-simulation \
            --signal-prn 12 \
            --doppler 3000 \
            --cn0 40 \
            --signal-time-offset 712e-6 \
            --caf-time-center 712e-6 \
            --samp_rate 8000000 \
            --duration 0.3 \
            --random-seed 0 \
            --json-output "${DIR}/${offset_fmt}.json" \
            --plots-dir "$OUTDIR" \
            --coherent-integration 10e-3 \
            --min-doppler=2500 \
            --max-doppler=3500 \
            --max-delay 1e-3 \
            --min-snr=-2 \
            --max-snr 100 \
            --caf-doppler-span=10e3 \
            --doppler-oversampling 8 \
            --prns 12 \
            --non-coherent-integrations 1 \
            --time-offset ${offset}e-3; \
    done; \
    ffmpeg -y -framerate 10 -pattern_type glob \
        -i 'acquisition-results/doppler-spread-sim/offset_*/CAF_G12.png' \
        -pix_fmt yuv420p -c:v libx265 -crf 18 -preset veryslow \
        "${DIR}/CAF_G12.mp4"

# fine analysis of G31 in OP76_0 dataset
op76:
    DIR="acquisition-results/OP76"; \
    FILE="sigmf/IQS_L1_20250315_130727_2000MS_S_OP76_0.sigmf-data"; \
    for offset in $(seq 0 1 1960); \
        do printf -v offset_fmt "%04d" $offset; \
        OUTDIR="${DIR}/offset_${offset_fmt}"; \
        gnss-acquisition --remove-half-lsb-bias \
            --plots-dir "$OUTDIR" \
            --coherent-integration 10e-3 \
            --min-doppler=-2300 \
            --max-doppler=-1300 \
            --min-delay 510e-6 \
            --max-delay 520e-6 \
            --caf-time-center 513e-6 \
            --min-snr=-2 \
            --max-snr 32 \
            --caf-doppler-span=10e3 \
            --doppler-oversampling 8 \
            --prns 31 \
            --non-coherent-integrations 1 \
            --time-offset ${offset}e-3 \
            "$FILE"; \
    done; \
    ffmpeg -y -framerate 10 -pattern_type glob \
        -i 'acquisition-results/OP76/offset_*/CAF_G31.png' \
        -pix_fmt yuv420p -c:v libx265 -crf 18 -preset veryslow \
        "acquisition-results/OP76_0_CAF_G31.mp4"; \
    rm -rf "${DIR}"
