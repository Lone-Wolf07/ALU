// -----------------------------------------------------------------------------
// Class: ALU Generator
// Description: The "Producer" of the verification environment.
//              It creates randomized transaction objects and sends them to the
//              Driver via a mailbox. It effectively decides "what" to test.
// -----------------------------------------------------------------------------

class alu_generator;
    
    // -------------------------------------------------------------------------
    // 1. Members
    // -------------------------------------------------------------------------
    // The blueprint for the data we want to create.
    alu_transaction trans;
    
    // The "Pipe" to send data to the Driver. 
    // We use a handle because the mailbox is created in the Environment.
    mailbox #(alu_transaction) gen2drv_mbx;
    
    // A synchronization flag. We trigger this to tell the Environment:
    // "I have finished generating all the requested tests."
    event done;
    
    // How many packets to create (set by the testbench/top).
    int num_transactions;

    // -------------------------------------------------------------------------
    // 2. Constructor
    // -------------------------------------------------------------------------
    // Gets the handle to the shared mailbox from the Environment.
    function new(mailbox #(alu_transaction) mbx);
        this.gen2drv_mbx = mbx;
    endfunction

    // -------------------------------------------------------------------------
    // 3. Main Execution Task
    // -------------------------------------------------------------------------
    task run();
        $display("[GEN] Starting generation of %0d transactions...", num_transactions);

        for (int i = 0; i < num_transactions; i++) begin
            // A. Create a new empty transaction object
            trans = new();
            
            // B. Randomize it
            // This applies the constraints defined in the 'alu_transaction' class.
            // If randomization fails (e.g., conflicting constraints), we must stop.
            if (!trans.randomize()) begin
                $fatal("[GEN] Randomization failed at transaction %0d", i);
            end
            
            // C. Send to Driver (Put into Mailbox)
            // This is a blocking action. If the mailbox is full, the Generator 
            // pauses here until the Driver removes an item.
            gen2drv_mbx.put(trans);
            
            // (Optional) Print what we just sent
            // trans.display("[GEN]"); 
        end
        
        // D. Signal Completion
        // We trigger the 'done' event so the Environment knows to start the
        // "drain time" (waiting for the last transaction to finish processing).
        $display("[GEN] Generation complete. Triggering 'done' event.");
        -> done; 
    endtask

endclass
