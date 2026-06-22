proc wave_detail_level {} {
    if {[info exists ::env(KAD_WAVE_DETAIL)]} {
        return $::env(KAD_WAVE_DETAIL)
    }
    return "compact"
}

proc make_group {name} {
    set grp ""
    if {[catch {set grp [add_wave_group $name]} err]} {
        catch {add_wave -divider $name}
        return ""
    }
    return $grp
}

proc add_obj_to_group {grp obj radix} {
    if {$grp eq ""} {
        if {$radix eq ""} {
            catch {add_wave $obj}
        } else {
            catch {add_wave -radix $radix $obj}
        }
    } else {
        if {$radix eq ""} {
            catch {add_wave -into $grp $obj}
        } else {
            catch {add_wave -into $grp -radix $radix $obj}
        }
    }
}

proc add_sig {grp pattern {radix ""}} {
    set objs [get_objects -quiet -r $pattern]
    if {[llength $objs] == 0} {
        return
    }
    foreach obj $objs {
        add_obj_to_group $grp $obj $radix
    }
}

proc add_many {grp radix signals} {
    foreach sig $signals {
        add_sig $grp $sig $radix
    }
}

proc add_shadow_elem {grp bank idx} {
    set patterns [list \
        [format {/*/shadow_bank%d[%d]} $bank $idx] \
        [format {/*/shadow_bank%d\[%d\]} $bank $idx] \
    ]
    foreach pattern $patterns {
        set objs [get_objects -quiet -r $pattern]
        if {[llength $objs] > 0} {
            foreach obj $objs {
                add_obj_to_group $grp $obj unsigned
            }
            return
        }
    }
    return
}

proc add_shadow_bank_sample {grp bank} {
    foreach idx {0 1 2 3 31 32 33 63} {
        add_shadow_elem $grp $bank $idx
    }
}

proc add_all_bram_ports {grp} {
    add_many $grp unsigned {
        /*/dut/coef_ena_bram0
        /*/dut/coef_wea_bram0
        /*/dut/coef_addra_bram0
        /*/dut/coef_dina_bram0
        /*/dut/coef_enb_bram0
        /*/dut/coef_web_bram0
        /*/dut/coef_addrb_bram0
        /*/dut/coef_dinb_bram0
        /*/dut/coef_ena_bram1
        /*/dut/coef_wea_bram1
        /*/dut/coef_addra_bram1
        /*/dut/coef_dina_bram1
        /*/dut/coef_enb_bram1
        /*/dut/coef_web_bram1
        /*/dut/coef_addrb_bram1
        /*/dut/coef_dinb_bram1
        /*/dut/coef_ena_bram2
        /*/dut/coef_wea_bram2
        /*/dut/coef_addra_bram2
        /*/dut/coef_dina_bram2
        /*/dut/coef_enb_bram2
        /*/dut/coef_web_bram2
        /*/dut/coef_addrb_bram2
        /*/dut/coef_dinb_bram2
        /*/dut/coef_ena_bram3
        /*/dut/coef_wea_bram3
        /*/dut/coef_addra_bram3
        /*/dut/coef_dina_bram3
        /*/dut/coef_enb_bram3
        /*/dut/coef_web_bram3
        /*/dut/coef_addrb_bram3
        /*/dut/coef_dinb_bram3
    }
}

if {[info exists ::env(KAD_WAVE_MODE)]} {
    set wave_mode $::env(KAD_WAVE_MODE)
} else {
    set wave_mode "unknown"
}

if {[info exists ::env(KAD_WAVE_PROFILE)]} {
    set wave_profile $::env(KAD_WAVE_PROFILE)
} else {
    set wave_profile "unknown"
}

if {[info exists ::env(KAD_WAVE_RUNTIME)]} {
    set wave_runtime $::env(KAD_WAVE_RUNTIME)
} else {
    set wave_runtime "10us"
}
regsub -all {\s+} $wave_runtime "" wave_runtime
set wave_detail [wave_detail_level]

catch {configure wave -namecolwidth 340}
catch {configure wave -valuecolwidth 180}
catch {configure wave -signalnamewidth 1}

set g [make_group "00_MODE_RESET_START"]
add_many $g "" {
    /*/clk
    /*/aresetn
    /*/start
    /*/KAD_Mode
    /*/Multi_Mode
}

set g [make_group "01_TOP_PHASES_READ_COMPUTE_WRITE"]
add_many $g "" {
    /*/dut/read_working
    /*/dut/compu_working
    /*/dut/write_working
    /*/dut/read_start
    /*/dut/read_done
    /*/dut/compute_start
    /*/dut/compute_done
    /*/dut/write_start
    /*/dut/write_done
    /*/dut/module_done
}
add_many $g unsigned {
    /*/dut/cur_state
    /*/dut/next_state
}

set g [make_group "02_INPUT_AXI_STREAM"]
add_many $g "" {
    /*/Rm_tvalid
    /*/Rm_tready
    /*/Rm_tlast
}
add_many $g unsigned {
    /*/Rm_tdata
    /*/in_idx
    /*/send_done
}

set g [make_group "03_WRITE_BANK_MINIMAL_AND_COE_SAMPLE"]
add_many $g unsigned {
    /*/dut/u_KAD_NTT_mem_read/counter
    /*/dut/u_KAD_NTT_mem_read/counter_1
    /*/dut/u_KAD_NTT_mem_read/rev_counter
    /*/dut/u_KAD_NTT_mem_read/data1
    /*/dut/u_KAD_NTT_mem_read/data2
}
add_many $g "" {
    /*/dut/u_KAD_NTT_mem_read/rd_en
}
add_shadow_bank_sample $g 0
add_shadow_bank_sample $g 1
add_shadow_bank_sample $g 2
add_shadow_bank_sample $g 3

set g [make_group "04_COMPUTE_OVERVIEW"]
add_many $g unsigned {
    /*/dut/u_top_NTT/rd_addr
    /*/dut/u_top_NTT/wr_addr
    /*/dut/u_top_NTT/layer
    /*/dut/u_top_NTT/level
    /*/dut/u_top_NTT/PE1_out_0
    /*/dut/u_top_NTT/PE1_out_1
    /*/dut/u_top_NTT/PE1_out_2
    /*/dut/u_top_NTT/PE1_out_3
}
add_many $g "" {
    /*/dut/u_top_NTT/switch
}

set g [make_group "05_TWIDDLE_ROM"]
add_many $g unsigned {
    /*/dut/u_top_NTT/inst_ALU/inst_rom_tw/rom_tw_cnt
    /*/dut/u_top_NTT/inst_ALU/inst_rom_tw/tw1
    /*/dut/u_top_NTT/inst_ALU/inst_rom_tw/tw2
    /*/dut/u_top_NTT/inst_ALU/inst_rom_tw/tw3
}

set g [make_group "06_READOUT_AND_OUTPUT_AXI"]
add_many $g "" {
    /*/Ws_tvalid
    /*/Ws_tready
}
add_many $g unsigned {
    /*/dut/u_KAD_NTT_mem_write/cnt_128
    /*/dut/u_KAD_NTT_mem_write/cnt_128_ntt
    /*/dut/u_KAD_NTT_mem_write/ntt_out_issue
    /*/dut/u_KAD_NTT_mem_write/ntt_out_bank_d1
    /*/dut/u_KAD_NTT_mem_write/ntt_out_bank_d2
    /*/dut/u_KAD_NTT_mem_write/ntt_out_bank_d3
    /*/dut/u_KAD_NTT_mem_write/cnt_30
    /*/dut/u_KAD_NTT_mem_write/cnt_31
    /*/dut/u_KAD_NTT_mem_write/cnt_2
    /*/dut/u_KAD_NTT_mem_write/data1
    /*/dut/u_KAD_NTT_mem_write/data2
    /*/Ws_tdata
    /*/out_idx
}

set g [make_group "07_OUTPUT_ARRAY_AND_DUMP_FLAGS"]
add_many $g unsigned {
    /*/dut_out
}
add_many $g "" {
    /*/read_dump_done
    /*/compute_dump_done
    /*/capture_complete
}

if {$wave_detail eq "full"} {
    set g [make_group "80_FULL_INPUT_WRITE_BRAM_PORTS"]
    add_all_bram_ports $g

    set g [make_group "81_FULL_TWIDDLE_RAW"]
    add_many $g unsigned {
        /*/dut/u_top_NTT/inst_ALU/inst_rom_tw/tw
        /*/dut/u_top_NTT/inst_ALU/tw1
        /*/dut/u_top_NTT/inst_ALU/tw2
        /*/dut/u_top_NTT/inst_ALU/tw3
    }

    set g [make_group "82_FULL_COMPUTE_BANK_READ_VALUES"]
    add_many $g unsigned {
        /*/dut/coef_douta_bram0
        /*/dut/coef_doutb_bram0
        /*/dut/coef_douta_bram1
        /*/dut/coef_doutb_bram1
        /*/dut/coef_douta_bram2
        /*/dut/coef_doutb_bram2
        /*/dut/coef_douta_bram3
        /*/dut/coef_doutb_bram3
    }
}

puts "KAD profile wave setup loaded"
puts "mode=$wave_mode profile=$wave_profile runtime=$wave_runtime detail=$wave_detail"
puts "Wave groups use add_wave_group when available; fallback is divider-only."
puts "Compact view is for video: mode -> AXI input -> write bank sample -> compute -> twiddle -> readout/output."

restart
run $wave_runtime
