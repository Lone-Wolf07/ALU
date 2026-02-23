// -----------------------------------------------------------------------------
// Class: ALU Monitor
// Description: The "Observer" of the verification environment.
//              1. Captures INPUTS when 'valid' is high.
//              2. Waits one clock cycle (using a Queue).
//              3. Captures OUTPUTS (result/carry/zero).
//              4. Sends the complete packet to the Scoreboard.
// -----------------------------------------------------------------------------

class alu_monitor;
    
    // -------------------------------------------------------------------------
    // 1. Members
    // -------------------------------------------------------------------------
    // Handle to the physical wires (Virtual Interface)
    virtual alu_intf vif;
    
    // Output pipe: Sends observed transactions to the Scoreboard
    mailbox #(alu_transaction) mon2scb_mbx;
    
    // Pipeline Queue: 
    // Acts as a "Waiting Room." We store the Inputs here while we wait for 
    // the ALU to calculate the Output.
    // [$] denotes a dynamic queue.
    alu_transaction pipeline_q[$]; 
    
    // -------------------------------------------------------------------------
    // 2. Constructor
    // -------------------------------------------------------------------------
    function new(virtual alu_intf vif, mailbox #(alu_transaction) mbx);
        this.vif = vif;
        this.mon2scb_mbx = mbx;
    endfunction

    // -------------------------------------------------------------------------
    // 3. Main Monitoring Loop
    // -------------------------------------------------------------------------
    task run();
        forever begin
            // Synchronize to the same clock edge as the DUT
            @(posedge vif.clk);
            
            // -----------------------------------------------------------------
            // PHASE 1: OUTPUT CAPTURE (Completing the Oldest Transaction)
            // -----------------------------------------------------------------
            // Check if there is a transaction waiting in the "Waiting Room".
            // If yes, it means we captured its inputs in the PREVIOUS cycle, 
            // so its results must be ready on the wires NOW.
            if (pipeline_q.size() > 0) begin
                alu_transaction completed_trans;
                
                // Retrieve the oldest transaction (First-In, First-Out)
                completed_trans = pipeline_q.pop_front(); 
                
                // Read the output wires from the interface
                completed_trans.result = vif.result;
                completed_trans.carry  = vif.carry;
                completed_trans.zero   = vif.zero;
                
                // Verification Step: Send completed packet to Scoreboard
                mon2scb_mbx.put(completed_trans);
                
                // Logging
                completed_trans.display("[MON] Output Captured");
            end
            
            // -----------------------------------------------------------------
            // PHASE 2: INPUT CAPTURE (Starting a New Transaction)
            // -----------------------------------------------------------------
            // Check if the Driver is sending valid data right now.
            if (vif.valid) begin
                alu_transaction new_trans;
                new_trans = new();
                
                // Capture the input values from the interface
                new_trans.a  = vif.a;
                new_trans.b  = vif.b;
                new_trans.op = vif.op;
                
                // Store in the "Waiting Room" (Queue)
                // We cannot read the result yet because the ALU takes 1 clock
                // cycle to compute. We will pop this in Phase 1 of the NEXT cycle.
                pipeline_q.push_back(new_trans); 
            end
        end
    endtask

endclass
