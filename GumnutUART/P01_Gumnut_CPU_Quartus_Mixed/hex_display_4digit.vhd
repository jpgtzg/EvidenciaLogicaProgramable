LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;

ENTITY hex_display_4digit IS
    PORT(
        clk      : IN  STD_LOGIC;
        rst      : IN  STD_LOGIC;
        number   : IN  UNSIGNED(15 DOWNTO 0); -- 4 hex digits: [15:12]=dig1, [11:8]=dig2, [7:4]=dig3, [3:0]=dig4
        -- Segment outputs (active high, common cathode)
        segA     : OUT STD_LOGIC;
        segB     : OUT STD_LOGIC;
        segC     : OUT STD_LOGIC;
        segD     : OUT STD_LOGIC;
        segE     : OUT STD_LOGIC;
        segF     : OUT STD_LOGIC;
        segG     : OUT STD_LOGIC;
        segDP    : OUT STD_LOGIC;
        -- Digit select (active high via NPN)
        dig1     : OUT STD_LOGIC;
        dig2     : OUT STD_LOGIC;
        dig3     : OUT STD_LOGIC;
        dig4     : OUT STD_LOGIC
    );
END hex_display_4digit;

ARCHITECTURE behavioral OF hex_display_4digit IS

    -- Refresh counter: at 50MHz, divide down to ~1kHz per digit (250Hz * 4)
    -- 50_000_000 / 4 / 1000 = 12500 counts per digit
    CONSTANT COUNT_MAX : INTEGER := 12499;
    SIGNAL refresh_count : INTEGER RANGE 0 TO COUNT_MAX := 0;
    SIGNAL digit_sel     : UNSIGNED(1 DOWNTO 0) := "00"; -- which digit is active
    SIGNAL current_digit : UNSIGNED(3 DOWNTO 0);         -- value of active digit
    SIGNAL seg_out       : STD_LOGIC_VECTOR(6 DOWNTO 0); -- decoded segments (A-G)

BEGIN

    -- Refresh counter and digit selector
    PROCESS(clk, rst)
    BEGIN
        IF rst = '1' THEN
            refresh_count <= 0;
            digit_sel     <= "00";
        ELSIF rising_edge(clk) THEN
            IF refresh_count = COUNT_MAX THEN
                refresh_count <= 0;
                digit_sel     <= digit_sel + 1;
            ELSE
                refresh_count <= refresh_count + 1;
            END IF;
        END IF;
    END PROCESS;

    -- Select which digit value to decode
    WITH digit_sel SELECT current_digit <=
        number(15 DOWNTO 12) WHEN "00",
        number(11 DOWNTO 8)  WHEN "01",
        number(7  DOWNTO 4)  WHEN "10",
        number(3  DOWNTO 0)  WHEN OTHERS;

    -- 7-segment decoder (A-G, no DP)
    WITH current_digit SELECT seg_out <=
        "1111110" WHEN "0000", -- 0: A,B,C,D,E,F
        "0110000" WHEN "0001", -- 1: B,C
        "1101101" WHEN "0010", -- 2: A,B,D,E,G
        "1111001" WHEN "0011", -- 3: A,B,C,D,G
        "0110011" WHEN "0100", -- 4: B,C,F,G
        "1011011" WHEN "0101", -- 5: A,C,D,F,G
        "1011111" WHEN "0110", -- 6: A,C,D,E,F,G
        "1110000" WHEN "0111", -- 7: A,B,C
        "1111111" WHEN "1000", -- 8: all
        "1111011" WHEN "1001", -- 9: A,B,C,D,F,G
        "1110111" WHEN "1010", -- A
        "0011111" WHEN "1011", -- b
        "1001110" WHEN "1100", -- C
        "0111101" WHEN "1101", -- d
        "1001111" WHEN "1110", -- E
        "1000111" WHEN OTHERS; -- F

    -- Assign segments (seg_out bits: 6=A, 5=B, 4=C, 3=D, 2=E, 1=F, 0=G)
    segA <= seg_out(6);
    segB <= seg_out(5);
    segC <= seg_out(4);
    segD <= seg_out(3);
    segE <= seg_out(2);
    segF <= seg_out(1);
    segG <= seg_out(0);
    segDP <= '0'; -- off by default, can expose as input if needed

    -- Digit select: only active digit is high
    dig1 <= '1' WHEN digit_sel = "00" ELSE '0';
    dig2 <= '1' WHEN digit_sel = "01" ELSE '0';
    dig3 <= '1' WHEN digit_sel = "10" ELSE '0';
    dig4 <= '1' WHEN digit_sel = "11" ELSE '0';

END behavioral;