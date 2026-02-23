// -----------------------------------------------------------------------------
// Class: ALU Driver
// Description: The "Consumer" of the verification environment.
//              It pulls transaction objects from the mailbox and drives the
//              physical signals on the Virtual Interface, synchronized to the clock.
// -----------------------------------------------------------------------------

class alu_driver;
    
    // -------------------------------------------------------------------------
    // 1. Members
    // -------------------------------------------------------------------------
    // Handle to the physical wires (Virtual Interface)
    virtual alu_intf vif;
    
    // Input source: Mailbox from Generator
    mailbox #(alu_transaction) gen2drv_mbx;
    
    // -------------------------------------------------------------------------
    // 2. Constructor
    // -------------------------------------------------------------------------
    function new(virtual alu_intf vif, mailbox #(alu_transaction) mbx);
        this.vif = vif;
        this.gen2drv_mbx = mbx;
    endfunction

    // -------------------------------------------------------------------------
    // 3. Main Drive Loop
    // -------------------------------------------------------------------------
    task run();
        // A. Initialization
        // Ensure the 'valid' signal starts low so we don't send garbage to the DUT.
        vif.valid <= 0; 
        
        // B. Infinite Loop
        // The Driver never "finishes" on its own. It just waits for more work.
        // It is stopped forcefully by the Environment when the test ends.
        forever begin
            alu_transaction trans;
            
            // 1. Fetch Data (Blocking)
            // If the mailbox is empty, the Driver SLEEPS here.
            // It only wakes up when the Generator puts something in.
            gen2drv_mbx.get(trans); 
            
            // 2. Synchronize to Hardware Clock
            // We want to drive signals relative to the clock edge, just like real hardware.
            @(posedge vif.clk);
            
            // 3. Drive the Signals
            // We use Non-Blocking Assignments (<=) to schedule these updates
            // efficiently without race conditions.
            vif.valid <= 1;       // Signal "Data Valid" to Monitor/DUT
            vif.a     <= trans.a; // Put operand A on the wires
            vif.b     <= trans.b; // Put operand B on the wires
            vif.op    <= trans.op; // Put opcode on the wires
            
            // Log what we just drove for debugging
            trans.display("[DRV] Transferred to DUT");
            
            // 4. Hold Logic (The Pulse)
            // We need to keep 'valid' high for exactly ONE clock cycle so the 
            // DUT/Monitor can sample it reliably.
            @(posedge vif.clk);
            
            // 5. Cleanup
            // De-assert 'valid' so we don't accidentally drive the same data twice.
            vif.valid <= 0; 
        end
    endtask

endclass
