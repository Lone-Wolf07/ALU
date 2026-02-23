// -----------------------------------------------------------------------------
// Class: ALU Scoreboard
// Description: The "Judge" of the verification environment.
//              1. Receives observed transactions from the Monitor.
//              2. Calculates the EXPECTED result (Software Reference Model).
//              3. Compares EXPECTED vs. ACTUAL (DUT output).
//              4. Reports Pass/Fail.
// -----------------------------------------------------------------------------

class alu_scoreboard;
    
    // -------------------------------------------------------------------------
    // 1. Members
    // -------------------------------------------------------------------------
    mailbox #(alu_transaction) mon2scb_mbx; // Input pipe from Monitor
    int transactions_checked = 0;           // Counter for the Environment to track progress

    // -------------------------------------------------------------------------
    // 2. Constructor
    // -------------------------------------------------------------------------
    function new(mailbox #(alu_transaction) mbx);
        this.mon2scb_mbx = mbx;
    endfunction

    // -------------------------------------------------------------------------
    // 3. Main Verification Loop
    // -------------------------------------------------------------------------
    task run();
        forever begin
            alu_transaction trans;
            
            // Temporary variables to hold our "Golden" calculation
            logic [7:0] expected_result;
            logic       expected_carry;
            logic       expected_zero;
            
            // A. Get the Packet (Blocking wait)
            mon2scb_mbx.get(trans);

            // -----------------------------------------------------------------
            // B. The Reference Model (Golden Model)
            // -----------------------------------------------------------------
            // We re-implement the logic of the ALU using high-level behavior.
            // If the DUT logic is complex, this might be a C++ model or a 
            // separate high-level SystemVerilog function.
            case(trans.op)
                4'b0000: {expected_carry, expected_result} = trans.a + trans.b;      // ADD
                4'b0001: {expected_carry, expected_result} = trans.a - trans.b;      // SUB
                4'b0010: {expected_carry, expected_result} = {1'b0, trans.a & trans.b}; // AND
                4'b0011: {expected_carry, expected_result} = {1'b0, trans.a | trans.b}; // OR
                4'b0100: {expected_carry, expected_result} = {1'b0, trans.a ^ trans.b}; // XOR
                default: {expected_carry, expected_result} = 9'b0;
            endcase
            
            // Calculate Expected Zero Flag
            expected_zero = (expected_result == 0);

            // -----------------------------------------------------------------
            // C. The Comparison (Actual vs Expected)
            // -----------------------------------------------------------------
            if ((trans.result != expected_result) || 
                (trans.carry  != expected_carry)  || 
                (trans.zero   != expected_zero)) begin
                
                // FAILURE CASE: Print detailed debug info
                $error("[SCB] FAIL! Operation: %0d (%s)", trans.op, get_op_name(trans.op));
                $error("      Inputs:   A=%0d, B=%0d", trans.a, trans.b);
                $error("      Expected: Res=%0d, Carry=%0b, Zero=%0b", expected_result, expected_carry, expected_zero);
                $error("      Actual:   Res=%0d, Carry=%0b, Zero=%0b", trans.result, trans.carry, trans.zero);
            
            end else begin
                // SUCCESS CASE
                $display("[SCB] PASS: A=%0d, B=%0d, Op=%0d -> Res=%0d", 
                         trans.a, trans.b, trans.op, trans.result);
            end
            
            // D. Increment Counter (Used by Environment to detect end-of-test)
            transactions_checked++;
        end
    endtask
    
    // Helper function for pretty printing opcodes
    function string get_op_name(logic [3:0] op);
        case(op)
            4'b0000: return "ADD";
            4'b0001: return "SUB";
            4'b0010: return "AND";
            4'b0011: return "OR";
            4'b0100: return "XOR";
            default: return "UNKNOWN";
        endcase
    endfunction

endclass
