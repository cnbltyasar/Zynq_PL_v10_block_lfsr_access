----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 14.12.2025 23:37:01
-- Design Name: 
-- Module Name: fredkin_gate - Behavioral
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

entity fredkin_gate is
    Port (
        u  : in  STD_LOGIC;  -- Control input
        x1 : in  STD_LOGIC;  -- Input 1
        x2 : in  STD_LOGIC;  -- Input 2
        v  : out STD_LOGIC;  -- Output control
        y1 : out STD_LOGIC;  -- Output 1
        y2 : out STD_LOGIC   -- Output 2
    );
end fredkin_gate;

architecture Behavioral of fredkin_gate is
    -- Declare intermediate signals for all operations
    signal u_wire : STD_LOGIC;        -- To preserve 'u'
    signal x1_wire : STD_LOGIC;       -- To preserve 'x1'
    signal x2_wire : STD_LOGIC;       -- To preserve 'x2'
    signal not_u : STD_LOGIC;         -- To preserve NOT u
    signal and1 : STD_LOGIC;          -- NOT u AND x1
    signal and2 : STD_LOGIC;          -- u AND x2
    signal and3 : STD_LOGIC;          -- u AND x1
    signal and4 : STD_LOGIC;          -- NOT u AND x2
    signal or1 : STD_LOGIC;           -- Y1 intermediate value (OR of and1 and and2)
    signal or2 : STD_LOGIC;           -- Y2 intermediate value (OR of and3 and and4)

    -- Apply KEEP attribute to all signals
    attribute keep : string;
    attribute keep of u_wire, x1_wire, x2_wire, not_u, and1, and2, and3, and4, or1, or2 : signal is "true";

begin
    -- Map inputs to wires to preserve them
    u_wire <= u;
    x1_wire <= x1;
    x2_wire <= x2;

    -- Compute intermediate signals
    not_u <= not u_wire;              -- NOT u
    and1 <= not_u and x1_wire;        -- NOT u AND x1
    and2 <= u_wire and x2_wire;       -- u AND x2
    or1 <= and1 or and2;              -- Y1 = (NOT u AND x1) OR (u AND x2)

    and3 <= u_wire and x1_wire;       -- u AND x1
    and4 <= not_u and x2_wire;        -- NOT u AND x2
    or2 <= and3 or and4;              -- Y2 = (u AND x1) OR (NOT u AND x2)

    -- Final output signals
    v <= u_wire after 1ns;                      -- Control output is the same as 'u'
    y1 <= or1  after 1ns;                        -- Output Y1
    y2 <= or2  after 1ns;                        -- Output Y2
end Behavioral;
