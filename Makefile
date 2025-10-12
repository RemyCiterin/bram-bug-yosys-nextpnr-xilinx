FAMILY = artix7
PART = xc7a200tsbg484-1
DBPART = $(shell echo ${PART} | sed -e 's/-[0-9]//g')
XDC ?= nexysvideo.xdc

LIB = \
			src/Top.v \
			src/Top2.v \
			simulation/Block*v \
			simulation/pll_nexys_video.v \
			Verilog/*.v

.PHONY: compile
compile:
	cabal run blarney-test -- --enable-name-prop

.PHONY: clean
clean:
	@rm -f build/*.bit
	@rm -f build/*.frames
	@rm -f build/*.fasm
	@rm -f build/*.json
	@rm -f build/*.bin
	@rm -f build/*.bba

.PHONY: pnrclean
pnrclean:
	rm build/*.fasm build/*.frames build/*.bit

.PHONY: program
program:
	sudo openFPGALoader --board nexysVideo --bitstream build/mkTop.bit

.PHONY: yosys_minimal
yosys_minimal:
	yosys -q -p \
		"synth_xilinx -flatten -abc9 -arch xc7 -top mkTop2; write_json build/mkTop.json" \
		$(LIB)
	./filter_scopeinfo.py

.PHONY: yosys_dump
yosys_dump:
	yosys -q -p \
		"synth_xilinx -flatten -abc9 -arch xc7 -top mkTop; write_json build/mkTop.json" \
		$(LIB)
	./filter_scopeinfo.py

# The chip database only needs to be generated once
# that is why we don't clean it with make clean
db/${DBPART}.bin:
	${PYPY3} ${NEXTPNR_XILINX_PYTHON_DIR}/bbaexport.py \
		--device ${PART} --bba ${DBPART}.bba
	bbasm -l ${DBPART}.bba db/${DBPART}.bin
	rm -f ${DBPART}.bba

build/mkTop.fasm: build/mkTop.json db/${DBPART}.bin ${XDC}
	nextpnr-xilinx \
		--router router1 --chipdb db/${DBPART}.bin --xdc ${XDC} \
		--json build/mkTop.json --fasm $@

build/mkTop.frames: build/mkTop.fasm
	fasm2frames --part ${PART} --db-root ${PRJXRAY_DB_DIR}/${FAMILY} \
		build/mkTop.fasm > build/mkTop.frames

build/mkTop.bit: build/mkTop.frames
	xc7frames2bit \
		--part_file ${PRJXRAY_DB_DIR}/${FAMILY}/${PART}/part.yaml \
		--part_name ${PART} --frm_file build/mkTop.frames \
		--output_file build/mkTop.bit

.PHONY: nextpnr
nextpnr: build/mkTop.bit
