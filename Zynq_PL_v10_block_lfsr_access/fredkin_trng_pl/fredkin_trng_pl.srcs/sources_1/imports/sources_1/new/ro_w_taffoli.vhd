----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 21.12.2024 16:44:12
-- Design Name: 
-- Module Name: ro_w_taffoli - Behavioral
-- Project Name: 
-- Target Devices: 
-- Tool Versions: 
-- Description: 
-- 
-- Dependencies: 
-- 
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
-- 
----------------------------------------------------------------------------------


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity ro_w_taffoli is
Port (	
	osc_output : out STD_LOGIC;   -- Osc output
	enable     : in  STD_LOGIC  -- Ring Osc Enable Pin 
	);
end ro_w_taffoli;

architecture Behavioral of ro_w_taffoli is

    component ToffoliGate is
        Port (
            A : in STD_LOGIC;
            B : in STD_LOGIC;
            C : in STD_LOGIC;
            Q_A : out STD_LOGIC;
            Q_B : out STD_LOGIC;
            Q_C : out STD_LOGIC
        );
	end component;

    -- Intermediate signals for the Fredkin gate chain
    signal not1_out, not2_out, not3_out, not4_out, not5_out, not6_out, not7_out:  STD_LOGIC := '0' ;
   
	attribute keep : string;
    attribute keep of not1_out, not2_out, not3_out, not4_out, not5_out, not6_out, not7_out : signal is "true";
	
begin
	taffoli_1: ToffoliGate port map(
		A => '1',
		B => '1',
		C => not7_out when enable = '1' else '0',
		Q_A => open,
		Q_B => open,
		Q_C => not1_out
	);

	taffoli_2: ToffoliGate port map(
		A => '1',
		B => '1',
		C => not1_out,
		Q_A => open,
		Q_B => open,
		Q_C => not2_out
	);
	taffoli_3: ToffoliGate port map(
		A => '1',
		B => '1',
		C => not2_out,
		Q_A => open,
		Q_B => open,
		Q_C => not3_out
	);
	
	taffoli_4: ToffoliGate port map(
		A => '1',
		B => '1',
		C => not3_out,
		Q_A => open,
		Q_B => open,
		Q_C => not4_out
	);
	
	taffoli_5: ToffoliGate port map(
		A => '1',
		B => '1',
		C => not4_out,
		Q_A => open,
		Q_B => open,
		Q_C => not5_out
	);
	
	taffoli_6: ToffoliGate port map(
		A => '1',
		B => '1',
		C => not5_out,
		Q_A => open,
		Q_B => open,
		Q_C => not6_out
	);

	taffoli_7: ToffoliGate port map(
		A => '1',
		B => '1',
		C => not6_out,
		Q_A => open,
		Q_B => open,
		Q_C => not7_out
	);

	
	-- Output signal
    osc_output <= not7_out;
end Behavioral;
