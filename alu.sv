`timescale 1ns / 1ps // Defines simulation time units (1ns) and precision (1ps)

// -----------------------------------------------------------------------------
// Module: ALU (Arithmetic Logic Unit)
// Architecture: Two-Process Style (Combinational Logic + Sequential Logic)
// 
// Why this style?
// Separating logic (always_comb) from registers (always_ff) is cleaner and 
// fixes the "Zero Flag" timing bug. It ensures flags like 'zero' are calculated 
// based on the *new* result before the clock edge, so they are stored 
// simultaneously with the result.
// -----------------------------------------------------------------------------

module alu(
    input  logic       clk,      // System Clock
    input  logic       reset,    // Asynchronous Reset (Active High)
    input  logic [7:0] a,        // Operand A
    input  logic [7:0] b,        // Operand B
    input  logic [3:0] op,       // Operation Code
    output logic [7:0] result,   // Registered Result Output
    output logic       carry,    // Registered Carry Flag
    output logic       zero      // Registered Zero Flag
);

    // -------------------------------------------------------------------------
    // 1. Definition of Constants
    // -------------------------------------------------------------------------
    // Using 'enum' instead of magic numbers (e.g. 4'b0000) makes code readable 
    // and easier to debug in waveforms.
    typedef enum logic [3:0] {
        OP_ADD = 4'b0000,
        OP_SUB = 4'b0001,
        OP_AND = 4'b0010,
        OP_OR  = 4'b0011,
        OP_XOR = 4'b0100
    } opcode_t;

    // -------------------------------------------------------------------------
    // 2. Internal Wires (The "Next State")
    // -------------------------------------------------------------------------
    // These signals hold the calculation result *before* the clock edge strikes.
    // 'next_result_full' is 9 bits wide to capture the overflow (carry) bit
    // when adding two 8-bit numbers (e.g., 255 + 1 = 256, which is 9 bits).
    logic [8:0] next_result_full;
    
    // These are the separated components that will eventually go to the outputs.
    logic [7:0] next_result_8bit;
    logic       next_carry;
    logic       next_zero;

    // -------------------------------------------------------------------------
    // 3. COMBINATIONAL LOGIC BLOCK ( The "Calculator" )
    // -------------------------------------------------------------------------
    // 'always_comb' executes immediately whenever a, b, or op changes.
    // It does NOT wait for the clock.
    always_comb begin
        // A. Default Assignment
        // Prevents "unintentional latches" by ensuring next_result_full always 
        // has a value, even if 'op' is invalid.
        next_result_full = 9'b0;

        // B. Operation Logic
        case (op)
            // Arithmetic: The 9th bit captures the carry automatically.
            OP_ADD:  next_result_full = a + b;
            OP_SUB:  next_result_full = a - b;
            
            // Logic: Logic ops don't produce a carry, so we force the 9th bit 
            // to 0 using concatenation {1'b0, ...}
            OP_AND:  next_result_full = {1'b0, a & b};
            OP_OR :  next_result_full = {1'b0, a | b};
            OP_XOR:  next_result_full = {1'b0, a ^ b};
            
            // Safety: Handle undefined opcodes
            default: next_result_full = 9'b0;
        endcase

        // C. Signal Splitting
        next_carry       = next_result_full[8]; // MSB is the carry
        next_result_8bit = next_result_full[7:0]; // Lower 8 bits are the result
        
        // D. Zero Flag Calculation (The Fix)
        // We calculate 'next_zero' using 'next_result_8bit'.
        // Because this happens inside always_comb, it reflects the NEW result
        // instantly. In the previous buggy version, we checked the OLD 'result'.
        next_zero        = (next_result_8bit == 8'b0);
    end

    // -------------------------------------------------------------------------
    // 4. SEQUENTIAL LOGIC BLOCK ( The "Storage" )
    // -------------------------------------------------------------------------
    // This block acts purely as a set of D-Flip-Flops.
    // It takes the values calculated above and "stamps" them into the output
    // registers on the rising edge of the clock.
    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            // Asynchronous Reset: Clear all outputs immediately
            result <= 8'b0;
            carry  <= 1'b0;
            zero   <= 1'b0;
        end else begin
            // Synchronous Update: Latch the pre-calculated values
            result <= next_result_8bit;
            carry  <= next_carry;
            zero   <= next_zero; 
        end
    end

endmodule
