import { useCallback, useEffect, useState } from "react";
import { BrowserProvider, Contract, formatEther, parseEther } from "ethers";
import { CONTRACTS, ERC20_ABI, VAULT_ABI } from "../config";

export function useVault() {
  const [account, setAccount] = useState<string>("");
  const [balance, setBalance] = useState("0");
  const [staked, setStaked] = useState("0");
  const [pending, setPending] = useState("0");
  const [apr, setApr] = useState("0");
  const [status, setStatus] = useState("");
  const [loading, setLoading] = useState(false);

  const connect = useCallback(async () => {
    if (!window.ethereum) {
      setStatus("Install MetaMask to connect");
      return;
    }
    const provider = new BrowserProvider(window.ethereum);
    const accounts = await provider.send("eth_requestAccounts", []);
    setAccount(accounts[0]);
    setStatus("Connected");
  }, []);

  const refresh = useCallback(async () => {
    if (!account || !CONTRACTS.vault || !window.ethereum) return;
    const provider = new BrowserProvider(window.ethereum);
    const vault = new Contract(CONTRACTS.vault, VAULT_ABI, provider);
    const token = new Contract(CONTRACTS.stakingToken, ERC20_ABI, provider);

    const [bal, stk, pend, aprBps] = await Promise.all([
      token.balanceOf(account),
      vault.balanceOf(account),
      vault.pendingRewards(account),
      vault.aprBps(),
    ]);

    setBalance(formatEther(bal));
    setStaked(formatEther(stk));
    setPending(formatEther(pend));
    setApr((Number(aprBps) / 100).toFixed(2));
  }, [account]);

  useEffect(() => {
    refresh();
    const id = setInterval(refresh, 10_000);
    return () => clearInterval(id);
  }, [refresh]);

  const deposit = async (amount: string) => {
    if (!account) return;
    setLoading(true);
    setStatus("Depositing...");
    try {
      const provider = new BrowserProvider(window.ethereum!);
      const signer = await provider.getSigner();
      const token = new Contract(CONTRACTS.stakingToken, ERC20_ABI, signer);
      const vault = new Contract(CONTRACTS.vault, VAULT_ABI, signer);
      const value = parseEther(amount);

      const allowance = await token.allowance(account, CONTRACTS.vault);
      if (allowance < value) {
        setStatus("Approving...");
        await (await token.approve(CONTRACTS.vault, value)).wait();
      }

      await (await vault.deposit(value)).wait();
      setStatus("Deposit successful");
      await refresh();
    } catch (e: unknown) {
      setStatus(e instanceof Error ? e.message : "Deposit failed");
    } finally {
      setLoading(false);
    }
  };

  const withdraw = async (amount: string) => {
    if (!account) return;
    setLoading(true);
    setStatus("Withdrawing...");
    try {
      const provider = new BrowserProvider(window.ethereum!);
      const signer = await provider.getSigner();
      const vault = new Contract(CONTRACTS.vault, VAULT_ABI, signer);
      await (await vault.withdraw(parseEther(amount))).wait();
      setStatus("Withdraw successful");
      await refresh();
    } catch (e: unknown) {
      setStatus(e instanceof Error ? e.message : "Withdraw failed");
    } finally {
      setLoading(false);
    }
  };

  const claim = async () => {
    if (!account) return;
    setLoading(true);
    setStatus("Claiming rewards...");
    try {
      const provider = new BrowserProvider(window.ethereum!);
      const signer = await provider.getSigner();
      const vault = new Contract(CONTRACTS.vault, VAULT_ABI, signer);
      await (await vault.claimRewards()).wait();
      setStatus("Rewards claimed");
      await refresh();
    } catch (e: unknown) {
      setStatus(e instanceof Error ? e.message : "Claim failed");
    } finally {
      setLoading(false);
    }
  };

  return {
    account,
    balance,
    staked,
    pending,
    apr,
    status,
    loading,
    connect,
    deposit,
    withdraw,
    claim,
    configured: Boolean(CONTRACTS.vault),
  };
}

declare global {
  interface Window {
    ethereum?: unknown;
  }
}
