// -----------------------------------------------------------------------------
// Class: ALU Environment
// Description: The top-level container for the verification components.
//              It builds the hierarchy, connects mailboxes (data pipes), 
//              and manages the simulation timeline (start to finish).
// -----------------------------------------------------------------------------

class alu_env;
    
    // -------------------------------------------------------------------------
    // 1. Child Components (The Workers)
    // -------------------------------------------------------------------------
    alu_generator  gen;  // Creates random inputs
    alu_driver     drv;  // Drives inputs to the DUT
    alu_monitor    mon;  // Observes outputs from the DUT
    alu_scoreboard scb;  // Checks if outputs match expected results
    
    // -------------------------------------------------------------------------
    // 2. Communication Channels (The Pipes)
    // -------------------------------------------------------------------------
    // Mailboxes act like FIFOs (First-In-First-Out queues) to pass data safely 
    // between parallel threads.
    mailbox #(alu_transaction) gen2drv_mbx; // Generator -> Driver
    mailbox #(alu_transaction) mon2scb_mbx; // Monitor -> Scoreboard
    
    // Virtual Interface: The handle to the physical wires
    virtual alu_intf vif;
    
    // -------------------------------------------------------------------------
    // 3. Constructor (The Build Phase)
    // -------------------------------------------------------------------------
    function new(virtual alu_intf vif);
        this.vif = vif;
        
        // Initialize the communication pipes
        gen2drv_mbx = new();
        mon2scb_mbx = new();
        
        // Create the components and "wire" them together
        // notice we pass the mailboxes to the components that need them.
        gen = new(gen2drv_mbx);
        drv = new(vif, gen2drv_mbx);
        mon = new(vif, mon2scb_mbx);
        scb = new(mon2scb_mbx);
    endfunction

    // -------------------------------------------------------------------------
    // 4. Test Execution (The Run Phase)
    // -------------------------------------------------------------------------
    task test();
        // 'fork' starts multiple tasks in PARALLEL.
        fork
            gen.run(); // Produces data
            drv.run(); // Drives data (Usually a 'forever' loop)
            mon.run(); // Monitors data (Usually a 'forever' loop)
            scb.run(); // Checks data (Usually a 'forever' loop)
        join_any 
        // CRITICAL: We use 'join_any' because the Driver, Monitor, and Scoreboard 
        // usually run inside infinite loops. The Generator is the only one 
        // that finishes (after N transactions). 'join_any' lets us proceed 
        // as soon as the Generator is done.
    endtask
    
    // -------------------------------------------------------------------------
    // 5. Post-Test Check (The Cleanup Phase)
    // -------------------------------------------------------------------------
    task post_test();
        // Even though the Generator is done, the Driver might still be driving 
        // the last packet, or the Scoreboard might still be checking it.
        
        // Step A: Explicitly wait for Generator to say "I'm empty"
        wait(gen.done.triggered);
        
        // Step B: Wait until the Scoreboard has checked exactly as many 
        // items as the Generator created. This ensures no data was lost.
        wait(gen.num_transactions == scb.transactions_checked);
        
        // Final Reporting
        $display("---------------------------------------");
        $display(" [ENV] Verification Complete. Checked: %0d", scb.transactions_checked);
        $display("---------------------------------------");
    endtask

    // -------------------------------------------------------------------------
    // 6. Main Sequence
    // -------------------------------------------------------------------------
    task run();
        test();      // Start all threads
        post_test(); // Wait for everything to finish cleanly
        $finish;     // Stop the simulation
    endtask

endclass
