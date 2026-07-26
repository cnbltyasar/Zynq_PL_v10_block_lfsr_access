library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity ToffoliGate is
    Port (
        A : in STD_LOGIC;  -- First control bit
        B : in STD_LOGIC;  -- Second control bit
        C : in STD_LOGIC;  -- Target bit
        Q_A : out STD_LOGIC;  -- First control output (unchanged)
        Q_B : out STD_LOGIC;  -- Second control output (unchanged)
        Q_C : out STD_LOGIC   -- Target output (flipped if A and B are 1)
    );
end ToffoliGate;

architecture Behavioral of ToffoliGate is
    signal a_and_b, C_xor_ab:  STD_LOGIC := '0';
    
    -- Attribute to preserve intermediate signals
    attribute keep : string;
    attribute keep of a_and_b, C_xor_ab : signal is "true";
    
begin
    -- Control bits remain unchanged
    Q_A <= A  after 0.2 ns;
    Q_B <= B after 0.2 ns;
    
    -- Intermediate signals
    a_and_b <= A AND B after 1.23 ns;
    C_xor_ab <= C XOR a_and_b after 1.51ns; -- Use 'C' as the target bit
    
    -- Target output
    Q_C <= C_xor_ab after 0.1 ns;
end Behavioral;
