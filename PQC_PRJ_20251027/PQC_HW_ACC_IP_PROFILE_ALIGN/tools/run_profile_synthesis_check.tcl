if {$argc < 2} {
    puts "usage: vivado -mode batch -source run_profile_synthesis_check.tcl -tclargs <project_xpr> <out_csv>"
    exit 2
}

set project_xpr [lindex $argv 0]
set out_csv [lindex $argv 1]

open_project $project_xpr
reset_run synth_1
launch_runs synth_1 -jobs 4
wait_on_run synth_1

set status [get_property STATUS [get_runs synth_1]]
set progress [get_property PROGRESS [get_runs synth_1]]
set pass [expr {[string first "Complete" $status] >= 0 ? "PASS" : "FAIL"}]

set fp [open $out_csv w]
puts $fp "check,status,run_status,progress"
puts $fp "synthesis,$pass,\"$status\",\"$progress\""
close $fp

if {$pass ne "PASS"} {
    puts "Synthesis failed: $status"
    exit 1
}

puts "Synthesis PASS: $status"
close_project
