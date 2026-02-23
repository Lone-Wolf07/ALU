// -----------------------------------------------------------------------------
// Module: ALU Interface
// Description: Defines the physical bundle of wires that connects the 
//              Testbench (Driver/Monitor) to the DUT (ALU).
//              It allows Class-based objects to access hardware signals.
// -----------------------------------------------------------------------------

interface alu_intf(
    // Global inputs usually come from the top-level testbench
    input logic clk,
    input logic reset
);

    // -------------------------------------------------------------------------
    // 1. Inputs to the DUT (Stimulus)
    // -------------------------------------------------------------------------
    // The Driver will assign values to these signals.
    logic [7:0] a;      // Operand A
    logic [7:0] b;      // Operand B
    logic [3:0] op;     // Operation Code

    // -------------------------------------------------------------------------
    // 2. Outputs from the DUT (Response)
    // -------------------------------------------------------------------------
    // The Monitor will read these signals to verify correctness.
    logic [7:0] result; // Calculation Output
    logic       carry;  // Carry/Overflow Flag
    logic       zero;   // Zero Flag

    // -------------------------------------------------------------------------
    // 3. Testbench Synchronization Signals
    // -------------------------------------------------------------------------
    // 'valid' is likely not on the DUT itself, but used by the Driver to 
    // tell the Monitor: "Hey, I just put valid data on the lines!"
    logic       valid;

endinterface
