--------------------------------------------------------------------------------
-- Synchronous FIFO with empty/full flags, and handles simultaneous read/writes.
--
-- @version 0.1.0
--
-- @author Jordan Downie <jpjdownie.biz@gmail.com>
-- @section LICENSE
-- 
-- THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDER ``AS IS'' AND ANY EXPRESS
-- OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED WARRANTIES
-- OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE DISCLAIMED. IN
-- NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE FOR ANY
-- DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
-- (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
-- LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND
-- ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
-- (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF
-- THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;

entity fifo is
    generic(
        data_width : integer := 16;
        depth      : integer := 16
    );
    port(
        clk   : in std_logic;
        din   : in std_logic_vector(data_width-1 downto 0);
        dout  : out std_logic_vector(data_width-1 downto 0);
        wen   : in std_logic;
        ren   : in std_logic;
        full  : out std_logic;
        empty : out std_logic
    );
end fifo;

architecture rtl of fifo is

signal s_clk   : std_logic := '0';
signal s_din   : std_logic_vector(data_width - 1 downto 0) := (others => '0');
signal s_dout  : std_logic_vector(data_width - 1 downto 0) := (others => '0');
signal s_wen   : std_logic := '0';
signal s_ren   : std_logic := '0';
signal s_full  : std_logic := '0';
signal s_empty : std_logic := '0';

type t_fifo_arr is array (0 to depth - 1) of std_logic_vector(data_width-1 downto 0);
signal s_fifo_arr : t_fifo_arr := (others => (others => '0'));

signal s_w_ptr : integer range 0 to depth - 1 := 0;
signal s_r_ptr : integer range 0 to depth - 1 := 0;

begin

s_clk <= clk;

s_din <= din;
s_wen <= wen;
s_ren <= ren;

dout <= s_dout;
full <= s_full;
empty <= s_empty;

main : process(s_clk)
    variable do_write : boolean;
    variable do_read  : boolean;
    variable simul : boolean;
    variable v_w_ptr  : integer range 0 to depth - 1 := 0;
    variable v_r_ptr  : integer range 0 to depth - 1 := 0;
begin
    if rising_edge(s_clk) then

        simul := (s_wen = '1') and (s_ren = '1');
        do_write := (s_wen = '1') and ((s_full = '0') or simul);
        do_read  := (s_ren = '1') and ((s_empty = '0') or simul);

        v_w_ptr := s_w_ptr;
        v_r_ptr := s_r_ptr;

        -- Write only
        if do_write and not do_read then
            s_fifo_arr(s_w_ptr) <= s_din;
            if s_w_ptr = depth - 1 then
                s_w_ptr <= 0;
                v_w_ptr := 0;
            else
                s_w_ptr <= s_w_ptr + 1;
                v_w_ptr := v_w_ptr + 1;
            end if;
        
        -- Read only
        elsif do_read and not do_write then
            s_dout <= s_fifo_arr(s_r_ptr);
            if s_r_ptr = depth - 1 then
                s_r_ptr <= 0;
                v_r_ptr := 0;
            else
                s_r_ptr <= s_r_ptr + 1;
                v_r_ptr := v_r_ptr + 1;
            end if;

        -- Read and Write in same cycle
        elsif do_write and do_read then
            if s_empty = '1' then
                s_dout <= s_din;
            else
                s_dout <= s_fifo_arr(s_r_ptr);
                if s_r_ptr = depth - 1 then
                    s_r_ptr <= 0;
                    v_r_ptr := 0;
                else
                    s_r_ptr <= s_r_ptr + 1;
                    v_r_ptr := v_r_ptr + 1;
                end if;
            end if;
            s_fifo_arr(s_w_ptr) <= s_din;
            if s_w_ptr = depth - 1 then
                s_w_ptr <= 0;
                v_w_ptr := 0;
            else
                s_w_ptr <= s_w_ptr + 1;
                v_w_ptr := v_w_ptr + 1;
            end if;
        end if;
        
		 if v_w_ptr = v_r_ptr then
			  s_empty <= '1';
		 else
			  s_empty <= '0';
		 end if;

		 if ((v_w_ptr + 1) mod depth) = v_r_ptr then
			  s_full <= '1';
		 else
			  s_full <= '0';
		 end if;
    end if;
end process;

end architecture;