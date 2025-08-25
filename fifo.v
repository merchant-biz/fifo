////////////////////////////////////////////////////////////////////////////////
// Synchronous FIFO with empty/full flags, and handles simultaneous read/writes.
//
// @version 0.1.1
//
// @author Jordan Downie
// @section LICENSE
//
// THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDER ``AS IS'' AND ANY EXPRESS
// OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED WARRANTIES
// OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE DISCLAIMED. IN
// NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE FOR ANY
// DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
// (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
// LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND
// ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
// (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF
// THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
////////////////////////////////////////////////////////////////////////////////
module fifo #(
    parameter DATA_WIDTH = 16,
    parameter DEPTH = 16
  )(
    input  wire                 rst,
    input  wire                 clk,
    input  wire [DATA_WIDTH-1:0] din,
    output reg  [DATA_WIDTH-1:0] dout,
    input  wire                 wen,
    input  wire                 ren,
    output reg                  full,
    output reg                  empty
  );

  function integer clog2;
    input integer value;
    integer i;
    begin
      value = value - 1;
      for (i = 0; value > 0; i = i + 1)
        value = value >> 1;
      clog2 = (i == 0) ? 1 : i;
    end
  endfunction

  localparam PTRW      = clog2(DEPTH);
  localparam PTRW_ZERO = {PTRW{1'b0}};
  localparam [PTRW-1:0] DEPTH_M1 = DEPTH - 1;

  reg [DATA_WIDTH-1:0] fifo_arr [0:DEPTH-1];

  reg do_write = 1'b0;
  reg do_read  = 1'b0;
  reg simul    = 1'b0;

  reg [PTRW-1:0] w_ptr   = PTRW_ZERO;
  reg [PTRW-1:0] r_ptr   = PTRW_ZERO;
  reg [PTRW-1:0] v_w_ptr = PTRW_ZERO;
  reg [PTRW-1:0] v_r_ptr = PTRW_ZERO;

  // init memory
  integer i;
  initial
  begin
    for (i = 0; i < DEPTH; i = i + 1)
      fifo_arr[i] = {DATA_WIDTH{1'b0}};
  end

  always @(posedge clk)
  begin
    if (rst)
    begin
      dout  <= {DATA_WIDTH{1'b0}};
      w_ptr <= PTRW_ZERO;
      r_ptr <= PTRW_ZERO;
      empty <= 1'b1;
      full  <= 1'b0;
      for (i = 0; i < DEPTH; i = i + 1)
        fifo_arr[i] <= {DATA_WIDTH{1'b0}};
    end
    else
    begin
      simul    = wen && ren;
      do_write = wen && ((!full)  || simul);
      do_read  = ren && ((!empty) || simul);

      v_w_ptr  = w_ptr;
      v_r_ptr  = r_ptr;

      // write only
      if (do_write && !do_read)
      begin
        fifo_arr[w_ptr] <= din;
        if (w_ptr == DEPTH_M1)
        begin
          w_ptr   <= PTRW_ZERO;
          v_w_ptr = PTRW_ZERO;
        end
        else
        begin
          w_ptr   <= w_ptr + 1'b1;
          v_w_ptr = v_w_ptr + 1'b1;
        end

        // read only
      end
      else if (do_read && !do_write)
      begin
        dout <= fifo_arr[r_ptr];
        if (r_ptr == DEPTH_M1)
        begin
          r_ptr   <= PTRW_ZERO;
          v_r_ptr = PTRW_ZERO;
        end
        else
        begin
          r_ptr   <= r_ptr + 1'b1;
          v_r_ptr = v_r_ptr + 1'b1;
        end

        // write and read simultaneously
      end
      else if (do_write && do_read)
      begin
        if (empty)
        begin
          dout <= din; // bypass when empty
        end
        else
        begin
          dout <= fifo_arr[r_ptr];
          if (r_ptr == DEPTH_M1)
          begin
            r_ptr   <= PTRW_ZERO;
            v_r_ptr = PTRW_ZERO;
          end
          else
          begin
            r_ptr   <= r_ptr + 1'b1;
            v_r_ptr = v_r_ptr + 1'b1;
          end
        end

        fifo_arr[w_ptr] <= din;

        if (w_ptr == DEPTH_M1)
        begin
          w_ptr   <= PTRW_ZERO;
          v_w_ptr = PTRW_ZERO;
        end
        else
        begin
          w_ptr   <= w_ptr + 1'b1;
          v_w_ptr = v_w_ptr + 1'b1;
        end
      end

      // flag updates
      empty <= (v_w_ptr == v_r_ptr);

      // full = next write pointer wraps around to read pointer
      if (v_w_ptr == DEPTH_M1)
        full <= (PTRW_ZERO == v_r_ptr);
      else
        full <= ((v_w_ptr + 1'b1) == v_r_ptr);
    end
  end

endmodule
