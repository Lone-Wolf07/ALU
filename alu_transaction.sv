// -----------------------------------------------------------------------------
// Class: ALU Transaction
// Description: The "Data Packet" used to exchange information between 
//              components (Generator -> Driver -> Monitor -> Scoreboard).
//              It acts like an envelope containing:
//              1. The Questions (Stimulus inputs for the DUT)
//              2. The Answers (Response outputs from the DUT)
//              3. The Rules (Constraints for randomization)
// -----------------------------------------------------------------------------

class alu_transaction;

    // -------------------------------------------------------------------------
    // 1. Stimulus (Inputs) - Marked as 'rand'
    // -------------------------------------------------------------------------
    // The 'rand' keyword tells the SystemVerilog solver: 
    // "When I call .randomize(), please pick a random value for these variables."
    rand bit [7:0] a;   // Operand A
    rand bit [7:0] b;   // Operand B
    rand bit [3:0] op;  // Operation Code

    // -------------------------------------------------------------------------
    // 2. Response (Outputs) - NOT 'rand'
    // -------------------------------------------------------------------------
    // These variables hold the actual result captured from the hardware. 
    // They are NOT random; they are facts observed by the Monitor.
    bit [7:0] result;
    bit       carry;
    bit       zero;

    // -------------------------------------------------------------------------
    // 3. Constraints (The Rules)
    // -------------------------------------------------------------------------
    // Without constraints, the solver would pick purely random bits.
    // We need to guide it to generate useful test cases.

    // Constraint 1: Validity
    // The DUT only supports opcodes 0 to 4. If we send 15 (4'b1111), 
    // the ALU might behave unpredictably. This forces 'op' to be valid.
    constraint valid_op_c { 
        op inside {[0:4]}; 
    }

    // Constraint 2: Interesting Corner Cases
    // Pure randomness rarely picks A equal to B (1 in 256 chance).
    // We specifically want to test the case where A == B, because if the
    // operation is SUB (0001), the result will be 0. This tests the Zero Flag.
    //
    // 'dist' (Distribution) allows us to weigh the probability:
    //  - 1 := 2  --> (A==B) happens with weight 2 (approx 20%)
    //  - 0 := 8  --> (A!=B) happens with weight 8 (approx 80%)
    constraint corner_cases {
        (a == b) dist { 1 := 2, 0 := 8 }; 
    }

    // -------------------------------------------------------------------------
    // 4. Utility Functions
    // -------------------------------------------------------------------------
    // A helper function to print the packet contents to the simulation log.
    // 'tag' allows the Driver or Monitor to label the message (e.g., "[DRV]").
    function void display(string tag="");
        $display("[%s] Time=%0t | Op=%0d | A=%0d | B=%0d | Res=%0d | C=%b | Z=%b", 
                 tag, $time, op, a, b, result, carry, zero);
    endfunction

endclass
