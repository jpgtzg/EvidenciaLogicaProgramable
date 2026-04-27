LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;

ENTITY hex_decoder IS
    PORT(
		  digit : IN  UNSIGNED(3 DOWNTO 0);
        seg   : OUT STD_LOGIC_VECTOR(7 DOWNTO 0)  -- active low, (7=dp, 6=g ... 0=a)
    );
END hex_decoder;

ARCHITECTURE behavioral OF hex_decoder IS
BEGIN
    WITH digit SELECT
		 seg <= "11000000" WHEN to_unsigned(0,4),
				  "11111001" WHEN to_unsigned(1,4),
				  "10100100" WHEN to_unsigned(2,4),
				  "10110000" WHEN to_unsigned(3,4),
				  "10011001" WHEN to_unsigned(4,4),
				  "10010010" WHEN to_unsigned(5,4),
				  "10000010" WHEN to_unsigned(6,4),
				  "11111000" WHEN to_unsigned(7,4),
				  "10000000" WHEN to_unsigned(8,4),
				  "10010000" WHEN to_unsigned(9,4),
				  "10001000" WHEN to_unsigned(10,4),
				  "10000011" WHEN to_unsigned(11,4),
				  "11000110" WHEN to_unsigned(12,4),
				  "10100001" WHEN to_unsigned(13,4),
				  "10000110" WHEN to_unsigned(14,4),
				  "10001110" WHEN to_unsigned(15,4),
               "11111111" WHEN OTHERS;  -- blank
END behavioral;