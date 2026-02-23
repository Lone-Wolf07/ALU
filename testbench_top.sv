// -----------------------------------------------------------------------------
// Module: Testbench Top
// Description: The top-level hierarchy that connects the "Hardware" (DUT)
//              to the "Software" (Verification Environment).
// -----------------------------------------------------------------------------

module testbench_top;

    // -------------------------------------------------------------------------
    // 1. Simulation Parameters & Signals
    // -------------------------------------------------------------------------
    // 'bit' is 2-state (0,1). We use it for the clock to speed up simulation.
    bit clk;
    bit reset;
    
    // Define clock period in time units (e.g., 10ns) to avoid magic numbers
    parameter CLK_PERIOD = 10; 

    // -------------------------------------------------------------------------
    // 2. Clock Generation
    // -------------------------------------------------------------------------
    // Oscillate the clock every half-period forever.
    always #(CLK_PERIOD/2) clk = ~clk;

    // -------------------------------------------------------------------------
    // 3. Interface Instantiation (The Bridge)
    // -------------------------------------------------------------------------
    // The Interface groups all signals (a, b, op, result...) into one bundle called 'vif'.
    // This allows us to pass physical wires to the software objects (classes).
    alu_intf vif(clk, reset);

    // -------------------------------------------------------------------------
    // 4. DUT (Device Under Test) Connection
    // -------------------------------------------------------------------------
    // We instantiate the ALU and connect its ports to the Interface signals.
    alu dut (
        .clk    (vif.clk),
        .reset  (vif.reset),
        .a      (vif.a),
        .b      (vif.b),
        .op     (vif.op),
        .result (vif.result),
        .carry  (vif.carry),
        .zero   (vif.zero)
    );

    // -------------------------------------------------------------------------
    // 5. Test Execution (The "Software" side)
    // -------------------------------------------------------------------------
    // Declare the Environment Class handle.
    // 'alu_env' contains the Generator, Driver, and Monitor.
    alu_env anv;

    initial begin
        // A. Waveform Dumping (Optional but recommended for debugging)
        $dumpfile("dump.vcd"); 
        $dumpvars;

        // B. Initialization
        clk   = 0;
        reset = 1;

        // C. Apply Reset Pulse
        // Hold reset for one clock period, then release it.
        #CLK_PERIOD reset = 0;

        // D. Construct the Environment
        // We pass 'vif' to new() so the class can drive the physical DUT signals.
        anv = new(vif);
        
        // E. Configure the Test
        anv.gen.num_transactions = 20; // Tell generator to create 20 packets

        // F. Run the Test
        // env.run() is usually a blocking task that waits for completion.
        anv.run();

        // G. End Simulation
        $display("Testbench: All transactions complete. Finishing simulation.");
        $finish; 
    end

endmodule
